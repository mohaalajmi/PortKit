#include "gbwriter.h"
#include "offset.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>
#include <zlib.h>
uint32_t *host_slots;
extern int load_game(const uint8_t*,size_t);
extern const uint32_t *studio_frame(uint8_t,int16_t*,size_t*);
extern bool pk_save(const char*,char*,size_t),pk_load(const char*,char*,size_t);
int main(int argc,char **argv){
 FILE *f=fopen("build/Handheld","rb");assert(f);fseek(f,0,SEEK_END);
 long len=ftell(f);rewind(f);uint8_t *exe=malloc(len);assert(fread(exe,1,len,f)==len);fclose(f);
 uint8_t *rom=calloc(1,GB_CAP);size_t n=32768;
 if(argc==2){
    f=fopen(argv[1],"rb");assert(f);n=fread(rom,1,GB_CAP,f);fclose(f);
 }else{
    rom[0x104]=0xce;rom[0x105]=0xed;rom[0x143]=argc==3?128:0;
    for(int j=0x134;j<=0x14c;j++)rom[0x14d]-=rom[j]+1;
    // Alternate the background palette at each vertical blank.
    const uint8_t code[]={0xf3,0x06,0xe4,0xf0,0x44,0xfe,144,0x20,0xfa,0x78,0x2f,0x47,0xe0,0x47,0xf0,0x44,0xfe,144,0x28,0xfa,0x18,0xed};
    rom[0x100]=0xc3;rom[0x101]=0x50;rom[0x102]=1;
    memcpy(rom+0x150,code,sizeof code);
 }
 assert(!gb_compile(exe,len,GB_OFFSET,rom,n-1));
 assert(gb_compile(exe,len,GB_OFFSET,rom,n));
 host_slots=(uint32_t*)(exe+GB_OFFSET);
 assert(load_game(rom,n));
 int16_t audio[2048];size_t count;const uint32_t *frame=NULL;
 uint32_t last=0;int changes=0;
 for(int i=0;i<120;i++){
    frame=studio_frame(i==45?16:0,audio,&count);
    uint32_t hash=crc32(0,(void*)frame,160*144*4);changes+=hash!=last;last=hash;
 }
 assert(count>0&&changes);
 if(argc==1)assert(changes>50);
 assert(pk_save("build/test.state",NULL,0));studio_frame(0,audio,&count);
 assert(pk_load("build/test.state",NULL,0));
 printf("%s frames changed %d, samples %zu, crc %x\n",platform(rom,n),changes,count,last);
 if(argc==2){f=fopen("build/last.raw","wb");fwrite(frame,4,160*144,f);fclose(f);}
}
