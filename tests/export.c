#include <assert.h>
#include <stdio.h>
#include "offset.h"
#include "writer.h"
#include "gbwriter.h"
static uint8_t *read_item(const char *path,size_t *length){
 FILE *fp=fopen(path,"rb");assert(fp);fseek(fp,0,SEEK_END);
 *length=ftell(fp);rewind(fp);uint8_t *p=malloc(*length);assert(p&&fread(p,1,*length,fp)==*length);fclose(fp);return p;
}
#define APP "build/Payload/PortKit.app/"
#define GAME "Payload/Game.app/"
int main(void){
 Item items[]={{GAME "Game"},{GAME "Info.plist"},{GAME "Game.bin"},{GAME "Icon60@2x.png"},{GAME "Icon60@3x.png"},{GAME "SameBoy-LICENSE.txt"}};
 const char *paths[]={APP "handheld.dat",APP "title.plist",NULL,APP "Icon60@2x.png",APP "Icon60@3x.png",APP "SameBoy-LICENSE.txt"};
 uint8_t rom[32768]={0};rom[0x104]=0xce;rom[0x105]=0xed;rom[0x14d]=0xe7;
 rom[256]=0x18;rom[257]=0xfe;
 for(int i=0;i<6;i++){
   if(i==2){items[i].data=rom;items[i].len=sizeof rom;}
   else items[i].data=read_item(paths[i],&items[i].len);
 }
 assert(gb_compile((uint8_t*)items[0].data,items[0].len,GB_OFFSET,rom,sizeof rom));
 size_t cap=items[0].len+sizeof rom+2097152;
 uint8_t *data=malloc(cap);size_t len=archive(data,cap,items,6);assert(len>0);
 FILE *fp=fopen("build/check-export.ipa","wb");assert(fp&&fwrite(data,1,len,fp)==len);fclose(fp);
}
