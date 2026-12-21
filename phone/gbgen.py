"""Specialize SM83 operations and generate an ARM64 branch slot for each ROM byte."""
from pathlib import Path
import re
src=Path('gb/Core/sm83_cpu.c').read_text()
start=src.index('static opcode_t *opcodes[256]')
end=src.index('void GB_cpu_run',start)
names=re.sub(r'/\*.*?\*/','',src[start:end].split('{',1)[1].split('}')[0],flags=re.S)
names=[n.strip() for n in names.split(',') if n.strip()]
assert len(names)==256
wrappers=''.join(f'void pk_op{i}(GB_gameboy_t *gb){{{name}(gb,{i});}}\n' for i,name in enumerate(names))
wrappers+='static void (*const ram_ops[])(GB_gameboy_t *)={'+','.join('pk_op%d'%i for i in range(256))+'};\n'
wrappers+="""
#include <stdlib.h>
#ifndef HOST
extern const uint32_t gbslots[];
#else
extern uint32_t *host_slots;
#endif
static void pk_dispatch(GB_gameboy_t *gb,uint16_t addr,uint8_t opcode){
    if(addr<0x8000 && gb->boot_rom_finished && gb->rom_size && gb->rom_size<=2097152){
        unsigned bank=addr<0x4000?gb->mbc_rom0_bank:gb->mbc_rom_bank;
        unsigned index=(bank*16384u+(addr&16383))&(gb->rom_size-1);
        if(gb->rom[index]==opcode){
#ifdef HOST
            unsigned target=(host_slots[index]&0x03ffffffu)+index-2097152;
            if(target!=opcode)abort();
            ram_ops[target](gb);
#else
            ((void(*)(GB_gameboy_t*))(gbslots+index))(gb);
#endif
            return;
        }
    }
    // Writable code (including HRAM DMA routines) and bus conflicts.
    ram_ops[opcode](gb);
}
"""
src=src[:start]+wrappers+src[end:]
src=src.replace('uint8_t opcode = cycle_read(gb, gb->pc++);','uint16_t pk_pc=gb->pc; uint8_t opcode = cycle_read(gb, gb->pc++);')
assert src.count('opcodes[opcode](gb, opcode);')==1
Path('build/cpu.c').write_text(src.replace('opcodes[opcode](gb, opcode);','pk_dispatch(gb,pk_pc,opcode);'))
Path('build/gbslots.s').write_text('.text\n.p2align 4\n.globl _gbslots\n_gbslots:\n.space 8388608\n'+''.join(f'b _pk_op{i}\n' for i in range(256)))
