#include "cyc_core.h"
#include "cyc_run.h"
#include "cyc_recomp.h"
#include "hw_internal.h"
const CycRamView *const cyc_native_ram_views[1]={0};
const uint32_t cyc_native_ram_view_count=0,cyc_native_hook_site_count=0;
const CycHookSite cyc_native_hook_sites[1]={{0}};
bool cyc_native_has(uint16_t pc){return pc>=0x8000;}
bool cyc_native_prg_guard_available(void){return false;}
bool cyc_native_prg_code_byte(uint32_t offset){return true;}
#ifdef HOST
extern void (*ops[256])(unsigned);
static void (*blocks[262144])(unsigned);
static unsigned arg[262144];
#else
extern const uint32_t slots[];
#endif
void cyc_native_run(void){
 while(!hw_frame_done && !cyc_hook_hit && !cpu.jammed && cpu.pc>=0x8000){
   unsigned index=hw_prg_bank4(cpu.pc)*4096u+(cpu.pc&4095);
   if(index>=262144){cpu_jam();return;}
#ifdef HOST
   blocks[index](arg[index]);
#else
   ((void(*)(void))(slots+2*index))();
#endif
 }
}
int load_game(const uint8_t *cart,size_t n){
#ifdef HOST
 unsigned mask=cart[4]*16384-1;
 for(unsigned i=0;i<262144;i++){
   blocks[i]=ops[cart[16+(i&mask)]];
   arg[i]=cart[16+((i+1)&mask)]|(cart[16+((i+2)&mask)]<<8);
 }
#endif
 int pal=(cart[7]&8)?(cart[12]&1):(cart[9]&1);
 if(!cyc_load_ines(cart,n)||!cyc_set_region(pal?CYC_REGION_PAL:CYC_REGION_NTSC))return 0;
 cyc_power_on(0);cyc_run_power_on();cyc_audio_enable(48000);return pal?50:60;
}
const uint32_t *studio_frame(uint8_t buttons,int16_t *sound,size_t *count){
    cyc_set_controller(0,buttons);
    cyc_run_frame();
    *count=cyc_audio_read(sound,2048);
    return cyc_frame_argb();
}
const char    *cyc_native_program_name = NULL;  /* no PRG ROM check */
const uint32_t cyc_native_cart_hash = 0;
