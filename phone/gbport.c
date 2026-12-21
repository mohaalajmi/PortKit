#include "gb.h"
#include "gbwriter.h"
static GB_gameboy_t machine;
static uint32_t pixels[160*144];
static int16_t *audio;
static size_t samples;
static int active;
static uint32_t rgb(GB_gameboy_t *g,uint8_t r,uint8_t bgreen,uint8_t b){
 return 0xff000000u|((unsigned)r<<16)|(bgreen<<8)|b;
}
static void sample(GB_gameboy_t *g,GB_sample_t *s){
 if(audio&&samples<2048)audio[samples++]=(s->left+s->right)/2;
}
int load_game(const uint8_t *cart,size_t n){
 if(!gb_valid(cart,n))return 0;
 GB_gameboy_t *g=&machine;
 if(active)GB_free(g);
 int color=cart[0x143]&128;
 GB_init(g,color?GB_MODEL_CGB_E:GB_MODEL_DMG_B);active=1;
 GB_set_border_mode(g,GB_BORDER_NEVER);
 GB_set_pixels_output(g,pixels);GB_set_rgb_encode_callback(g,rgb);
 GB_set_sample_rate(g,48000);GB_apu_set_sample_callback(g,sample);
 GB_load_rom_from_buffer(g,cart,n);
 g->boot_rom_finished=true;
 g->pc=0x100;g->sp=0xfffe;
 g->af=color?0x1180:0x01b0;g->bc=color?0:0x13;
 g->de=color?0xff56:0xd8;g->hl=color?0x000d:0x14d;
 GB_write_memory(g,0xff26,0x80);GB_write_memory(g,0xff24,0x77);GB_write_memory(g,0xff25,0xf3);
 GB_write_memory(g,0xff47,0xfc);GB_write_memory(g,0xff40,0x91);
 return 60;
}
const uint32_t *studio_frame(uint8_t b,int16_t *sound,size_t *count){
 static const uint8_t bits[]={1,2,8,4,128,64,32,16};
 for(int i=0;i<8;i++)GB_set_key_state(&machine,i,(b&bits[i])!=0);
 samples=0;audio=sound;GB_run_frame(&machine);audio=NULL;*count=samples;return pixels;
}
bool pk_save(const char *path,char *e,size_t len){
 char tmp[2048];int n=snprintf(tmp,sizeof tmp,"%s.tmp",path);
 return n>0&&n<sizeof tmp&&!GB_save_state(&machine,tmp)&&!rename(tmp,path);
}
bool pk_load(const char *path,char *e,size_t len){return !GB_load_state(&machine,path);}
