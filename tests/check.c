#include "cyc_state.h"
#include <assert.h>
#include <stdio.h>
#include "writer.h"
#include "backend.c"
#include "offset.h"
void missing(unsigned pc){fprintf(stderr,"Unexpected PC %04x\n",pc);abort();}
int main(int argc,char **argv){
 unsigned m=atoi(argv[1]),banks=(m==0||m==3)?2:4,chr=(m==3||m==66)?2:0;
 unsigned char cart[MAX_GAME]={'N','E','S',26,banks,chr,m<<4,m&240};
 size_t size=16+banks*16384+chr*8192;
 unsigned char code[]={0x78,0xa9,m==66?0x11:1,0x8d,0,0x82,0xad,0,0x81,0x85,0,0x4c,11,0x80};
 for(int i=0;i<banks;i++){
  unsigned char *p=cart+16+i*16384;
  memcpy(p,code,sizeof code);p[256]=i+1;p[512]=255;p[16381]=128;
 }
 assert(valid(cart,size)&&!valid(cart,size-1));
 FILE *fp=fopen("build/Game","rb");assert(fp);fseek(fp,0,SEEK_END);
 long n=ftell(fp);rewind(fp);unsigned char *buf=malloc(n);
 assert(fread(buf,1,n,fp)==n);fclose(fp);
 assert(compileGame(buf,n,SLOT_OFFSET,cart,size));free(buf);
 assert(load_game(cart,size));
 int16_t sound[2048];size_t count;
 for(int i=0;i<3;i++)assert(studio_frame(0,sound,&count));
 printf("Mapper %u bank marker %u\n",m,cyc_cpu_ram()[0]);fflush(stdout);
 assert(cyc_run_native_cycles && cyc_cpu_ram()[0]==(m==2?2:m==7||m==66?3:1));
 uint8_t *state=NULL;size_t len=0;char err[256]={0};
 assert(cyc_state_save(&state,&len,err,sizeof err));
 uint64_t before=cyc_cycle_count();studio_frame(0,sound,&count);
 assert(cyc_cycle_count()>before);assert(!cyc_state_load(state,len-1,err,sizeof err));
 assert(cyc_state_load(state,len,err,sizeof err));assert(cyc_cycle_count()==before);free(state);
}
