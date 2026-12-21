#pragma once
#include "platform.h"
#define GB_CAP 2097152u
static int gb_valid(const uint8_t *p,size_t n){
 if(n<32768||n>GB_CAP||p[0x148]>6||n!=(32768u<<p[0x148])||p[0x149]>5)return 0;
 const char *s=platform(p,n);
 if(!s||(strcmp(s,"Game Boy")&&strcmp(s,"Game Boy Color")))return 0;
 unsigned m=p[0x147];
 return m<=3||(m>=15&&m<=19)||(m>=25&&m<=27);
}
static int gb_compile(uint8_t *file,size_t len,size_t off,const uint8_t *rom,size_t n){
 if(!gb_valid(rom,n)||off%4||off>len||len-off<GB_CAP*4+1024)return 0;
 uint32_t *slots=(uint32_t*)(file+off);
 for(unsigned i=0;i<256;i++)if((slots[GB_CAP+i]>>26)!=5)return 0;
 for(unsigned i=0;i<n;i++){
    if(slots[i])return 0;
    slots[i]=0x14000000u|(GB_CAP+rom[i]-i);
 }
 return 1;
}
