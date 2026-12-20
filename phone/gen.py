from pathlib import Path
import re
s=Path('upstream/runner/cyc/cpu6502_interp.c').read_text()
blocks=re.findall(r'^    case 0x([A-Fa-f0-9]+): \{(.*?)^    \}',s,re.M|re.S)
assert len(blocks)==256,len(blocks)
f=open('phone/instructions.c','w')
f.write('#include "cpu6502.h"\nstatic inline uint8_t operand(uint16_t pc,unsigned k,uint8_t val,unsigned flags){uint16_t a=pc+k;return (pc>>12)==(a>>12)?cpu_read_rom(a,val,flags):cpu_read(a,flags);}\n')
a=open('phone/table.s','w')
a.write('.section __TEXT,__text,regular,pure_instructions\n.p2align 4\n.globl _slots\n_slots:\n.rept 262144\n mov w0, #0\n b L0\n.endr\n')
for i,(code,body) in enumerate(blocks):
 assert int(code,16)==i
 for n in [1,2]:
  body=body.replace(f'cpu_read((uint16_t)(pc + {n}), ',f'operand(pc,{n}, (uint8_t)(args >> {(n-1)*8}), ')
 f.write('void op%d(unsigned args){uint16_t pc=cpu.pc; uint8_t b1=0,b2=0;if(cpu_fetch_rom(pc,%d)){cpu_interrupt(false);return;}%s\n}\n'%(i,i,body))
 a.write('L%d: b _op%d\n'%(i,i))
f.write('#ifdef HOST\nvoid (*ops[256])(unsigned)={'+','.join('op%d'%i for i in range(256))+'};\n#endif\n')
run=Path('upstream/runner/cyc/cyc_run.c').read_text()
start=run.index('            uint16_t pc = cpu.pc;',run.index('static void dispatch'))
end=run.index('        }\n    }\n}',start)
Path('phone/run.c').write_text(run[:start]+'            extern void missing(unsigned);\n            missing(cpu.pc);\n            hw_frame_done=true;\n'+run[end:])
