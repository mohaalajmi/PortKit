#pragma once
#include <stdint.h>
#include <string.h>
#define INPUT_LIMIT (32u*1024u*1024u)
static const char *platform(const uint8_t *p,size_t n){
 if(n>=16&&!memcmp(p,"NES\032",4))return "NES";
 if(n>=0xc0&&p[0xb2]==0x96){
  uint8_t sum=0x19;
  for(int i=0xa0;i<=0xbd;i++)sum+=p[i];
  if(!sum)return "Game Boy Advance";
 }
 if(n>=0x150&&p[0x104]==0xce&&p[0x105]==0xed){
  uint8_t sum=0;
  for(int i=0x134;i<=0x14c;i++)sum-=p[i]+1;
  if(sum==p[0x14d])return (p[0x143]&128)?"Game Boy Color":"Game Boy";
 }
 for(size_t end=32768;end>=8192;end/=2){
  if(n<end||memcmp(p+end-16,"TMR SEGA",8))continue;
  unsigned region=p[end-1]>>4;
  if(region==3||region==4)return "Master System";
  if(region>=5&&region<=7)return "Game Gear";
 }
 return NULL;
}
