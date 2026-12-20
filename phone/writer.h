#include <stdint.h>
#define MAX_GAME 327696u
#define SLOTS 262144u
#include <stdlib.h>
#include <strings.h>
#include <string.h>
#include <zlib.h>
static uint32_t rd(const unsigned char *p){uint32_t v;memcpy(&v,p,4);return v;}
static unsigned half(const unsigned char *p){return p[0]|(p[1]<<8);}
// Read one bounded iNES entry from an ordinary ZIP, without extracting paths.
static size_t extract(const unsigned char *p,size_t n,unsigned char *out){
 if(n<22 || n>4194304)return 0;
 size_t end=n-22;
 while(end && n-end<=65557 && rd(p+end)!=0x06054b50)end--;
 if(!end||rd(p+end)!=0x06054b50||half(p+end+20)!=n-end-22)return 0;
 size_t pos=rd(p+end+16),result=0;
 unsigned count=half(p+end+10);
 for(unsigned i=0;i<count;i++){
  if(pos+46>end||rd(p+pos)!=0x02014b50)return 0;
  const unsigned char *q=p+pos;
  size_t name=half(q+28);
  pos+=46+name+half(q+30)+half(q+32);
  if(pos>end)return 0;
  if(name<4||strncasecmp((const char*)q+46+name-4,".nes",4))continue;
  if(name>=9&&!memcmp(q+46,"__MACOSX/",9))continue;
  size_t a=rd(q+42),c=rd(q+20),len=rd(q+24);
  if(result||!len||len>MAX_GAME||a+30>end||rd(p+a)!=0x04034b50||(half(q+8)&1))return 0;
  a+=30+half(p+a+26)+half(p+a+28);
  if(a+c>end)return 0;
  if(half(q+10)==0 && c==len)memcpy(out,p+a,c);
  else if(half(q+10)==8){
   z_stream z={0};z.next_in=(Bytef*)(p+a);z.avail_in=c;z.next_out=out;z.avail_out=MAX_GAME;
   if(inflateInit2(&z,-15)!=Z_OK)return 0;
   int rc=inflate(&z,Z_FINISH);inflateEnd(&z);
   if(rc!=Z_STREAM_END||z.total_out!=len)return 0;
  }else return 0;
  if(crc32(0,out,len)!=rd(q+16))return 0;
  result=len;
 }
 return result;
}
static unsigned mapper(const unsigned char *p){return (p[6]>>4)|(p[7]&0xf0);}
static const char *board(unsigned m){
 switch(m){
 case 0:return "NROM";case 2:return "UxROM";case 3:return "CNROM";
 case 7:return "AxROM";case 66:return "GxROM";default:return NULL;
 }
}
static int valid(const unsigned char *p,size_t n){
 if(n<16||memcmp(p,"NES\032",4)||(p[6]&14)||(p[7]&7))return 0;
 if((p[7]&8)&&(p[8]||p[9]||(p[12]&3)>1))return 0;
 unsigned prg=p[4],chr=p[5];
 if(n!=16+16384u*prg+8192u*chr || n>MAX_GAME)return 0;
 if(!prg || (prg&(prg-1)) || (chr&(chr-1)))return 0;
 switch(mapper(p)){
 case 0:return prg<=2 && chr<=1;
 case 2:return prg>=2 && prg<=16 && !chr;
 case 3:return prg<=2 && chr>=1 && chr<=4;
 case 7:return prg>=2 && prg<=16 && !chr;
 case 66:return prg>=2 && prg<=8 && chr>=1 && chr<=4;
 default:return 0;
 }
}
// Each possible PRG start becomes an ARM64 MOVZ of the decoded operands
// followed by a direct B to one of the fixed instruction handlers.
static int compileGame(unsigned char *file,size_t n,size_t offset,const unsigned char *rom,size_t len){
 if(!valid(rom,len)||offset>n||n-offset<SLOTS*8+1024||offset%4)return 0;
 const unsigned char *prg=rom+16;unsigned mask=16384*rom[4]-1;
 uint32_t *s=(uint32_t*)(file+offset);
 for(unsigned i=0;i<SLOTS;i++){
   if(s[2*i]!=0x52800000||s[2*i+1]!=(0x14000000|((SLOTS*2)-2*i-1)))return 0;
   unsigned args=prg[(i+1)&mask]|(prg[(i+2)&mask]<<8);
   s[2*i]=0x52800000|(args<<5);
   s[2*i+1]=0x14000000|((SLOTS*2)+prg[i&mask]-2*i-1);
 }
 return 1;
}
typedef struct {const char *name;const unsigned char *data;size_t len;uint32_t crc,offset;} Item;
static void put16(unsigned char **p,unsigned v){*(*p)++=v;*(*p)++=v>>8;}
static void put32(unsigned char **p,unsigned v){put16(p,v);put16(p,v>>16);}
static size_t archive(unsigned char *out,size_t cap,Item *items,unsigned count){
 size_t needed=22;
 for(unsigned i=0;i<count;i++)needed+=76+2*strlen(items[i].name)+items[i].len;
 if(needed>cap)return 0;
 unsigned char *p=out;size_t start=0;
 for(unsigned dir=0;dir<2;dir++){
   if(dir)start=p-out;
   for(unsigned i=0;i<count;i++){
    Item *e=&items[i];unsigned l=strlen(e->name);
    if(dir){put32(&p,0x02014b50);put16(&p,0x0314);}
    else{e->offset=p-out;e->crc=crc32(0,e->data,e->len);put32(&p,0x04034b50);}
    put16(&p,20);put16(&p,0);put16(&p,0);put16(&p,0);put16(&p,0x5821);
    put32(&p,e->crc);put32(&p,e->len);put32(&p,e->len);put16(&p,l);put16(&p,0);
    if(dir){put16(&p,0);put16(&p,0);put16(&p,0);put32(&p,(i?0100644u:0100755u)<<16);put32(&p,e->offset);}
    memcpy(p,e->name,l);p+=l;
    if(!dir){memcpy(p,e->data,e->len);p+=e->len;}
   }
 }
 size_t size=(p-out)-start;
 put32(&p,0x06054b50);put32(&p,0);put16(&p,count);put16(&p,count);put32(&p,size);put32(&p,start);put16(&p,0);
 return p-out;
}
