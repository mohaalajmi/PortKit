#import <Foundation/Foundation.h>
int load_game(const uint8_t*,size_t);
int begin_game(void){
 NSData *data=[NSData dataWithContentsOfFile:[NSBundle.mainBundle pathForResource:@"Game" ofType:@"bin"]];
 if(data.length<16400)return 0;
 return load_game(data.bytes,data.length);
}
