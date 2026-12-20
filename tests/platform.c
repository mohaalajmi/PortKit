#include "platform.h"
#include <assert.h>
int main(void){
 uint8_t p[32768]={0};
 assert(!platform(p,sizeof p));
 p[0x104]=0xce;p[0x105]=0xed;
 for(int i=0;i<2;i++){
  p[0x143]=128*i;p[0x14d]=0;
  for(int j=0x134;j<=0x14c;j++)p[0x14d]-=p[j]+1;
  assert(!strcmp(platform(p,sizeof p),i?"Game Boy Color":"Game Boy"));
  p[0x14d]++;assert(!platform(p,sizeof p));
 }
 p[0xb2]=0x96;p[0xbd]=0x51;
 assert(!strcmp(platform(p,sizeof p),"Game Boy Advance"));
 p[0xbd]++;assert(!platform(p,sizeof p));
 for(int i=8192;i<=32768;i*=2){
  memcpy(p+i-16,"TMR SEGA",8);
  p[i-1]=0x40;assert(!strcmp(platform(p,i),"Master System"));
  p[i-1]=0x60;assert(!strcmp(platform(p,i),"Game Gear"));
  p[i-1]=0;
 }
 for(int i=0;i<32768;i++)assert(!platform(p,i));
}
