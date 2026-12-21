#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>

#import <GameController/GameController.h>
#ifdef PK_GB
#define WIDTH 160
#define HEIGHT 144
#define ASPECT 10.0/9
#define RATIO @"نسبة 10:9"
bool pk_save(const char*,char*,size_t);
bool pk_load(const char*,char*,size_t);
#define cyc_state_save_file pk_save
#define cyc_state_load_file pk_load
#else
#define WIDTH 256
#define HEIGHT 240
#define ASPECT 4.0/3
#define RATIO @"نسبة 4:3"
#include "cyc_state.h"
#endif
int begin_game(void);
static unsigned fault;
void missing(unsigned pc){fault=pc+1;}
const uint32_t *studio_frame(uint8_t,int16_t*,size_t*);
@interface GlassKey:UIButton
@end
@implementation GlassKey
-(void)setHighlighted:(BOOL)v{
    [super setHighlighted:v];
    self.backgroundColor=v?[UIColor colorWithWhite:1 alpha:.49]:[UIColor colorWithWhite:.04 alpha:.26];
    self.transform=v?CGAffineTransformMakeScale(.91,.91):CGAffineTransformIdentity;
}
@end
@interface Console : UIViewController{
    UIImageView *screen; UILabel *caption;
    NSMutableArray<UIButton*> *keys;
    CADisplayLink *clock;
    AVAudioEngine *engine;
    AVAudioPlayerNode *speaker;
    AVAudioFormat *format;
    BOOL paused,run,fit,hidden,connected;
    NSInteger opacity,sizePreset;
    double last,credit;
    int rate;
    UIView *pad;
    unsigned directions;
}
@end
@implementation Console
-(BOOL)prefersStatusBarHidden{return YES;}
-(BOOL)prefersHomeIndicatorAutoHidden{return YES;}
-(UIRectEdge)preferredScreenEdgesDeferringSystemGestures{return UIRectEdgeBottom;}
-(void)viewDidLoad{
    [super viewDidLoad];
    self.view.backgroundColor=UIColor.blackColor;
    self.view.multipleTouchEnabled=YES;
    screen=[UIImageView new];screen.layer.magnificationFilter=kCAFilterNearest;
    screen.contentMode=UIViewContentModeScaleToFill;
    [self.view addSubview:screen];
    caption=[UILabel new];caption.textColor=UIColor.whiteColor;
    caption.backgroundColor=[UIColor colorWithWhite:0 alpha:.65];
    caption.textAlignment=NSTextAlignmentCenter;
    [self.view addSubview:caption];
    NSUserDefaults *prefs=NSUserDefaults.standardUserDefaults;
    opacity=[prefs integerForKey:@"opacity"]%3;sizePreset=[prefs integerForKey:@"size"]%3;fit=[prefs boolForKey:@"fit"];
    keys=[NSMutableArray array];
    for(NSString *label in @[@"×",@"□",@"SELECT",@"START",@"▲",@"▼",@"◀",@"▶",@"☰",@"Ⅱ",@"△",@"○"]){
        NSInteger i=keys.count;
        GlassKey *k=[GlassKey new];k.tag=i;
        [k setTitle:label forState:UIControlStateNormal];
        k.titleLabel.font=[UIFont systemFontOfSize:i==2||i==3?11:i<2||i>=10?32:i>=8?19:17 weight:UIFontWeightSemibold];
        k.titleLabel.adjustsFontSizeToFitWidth=YES;
        k.layer.borderWidth=1.6;k.layer.borderColor=[UIColor colorWithWhite:1 alpha:.9].CGColor;
        k.layer.shadowOpacity=.55;k.layer.shadowRadius=2;k.layer.shadowOffset=CGSizeMake(0,1);
        [k setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        k.highlighted=NO;
        if(i>=8 && i<=10)[k addTarget:self action:@selector(action:) forControlEvents:UIControlEventTouchUpInside];
        [keys addObject:k];[self.view addSubview:k];
    }
    pad=[UIView new];[self.view addSubview:pad];
    UILongPressGestureRecognizer *drag=[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(direction:)];
    drag.minimumPressDuration=0;drag.allowableMovement=10000;
    [pad addGestureRecognizer:drag];
    engine=[AVAudioEngine new];speaker=[AVAudioPlayerNode new];
    format=[[AVAudioFormat alloc] initStandardFormatWithSampleRate:48000 channels:1];
    [engine attachNode:speaker];[engine connect:speaker to:engine.mainMixerNode format:format];
    [self boot];
    clock=[CADisplayLink displayLinkWithTarget:self selector:@selector(draw:)];
    clock.preferredFramesPerSecond=60;
    [clock addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(background:) name:UIApplicationWillResignActiveNotification object:nil];
}
-(void)direction:(UILongPressGestureRecognizer*)g{
    directions=0;
    if(g.state==UIGestureRecognizerStateBegan||g.state==UIGestureRecognizerStateChanged){
        CGPoint p=[g locationInView:pad]; CGFloat half=pad.bounds.size.width/2;
        CGFloat x=(p.x-half)/half,y=(p.y-half)/half;
        if(fabs(x)>.14 && fabs(x)>.5*fabs(y))directions|=x<0?2:1;
        if(fabs(y)>.14 && fabs(y)>.5*fabs(x))directions|=y<0?8:4;
    }
    for(int i=4;i<8;i++)keys[i].highlighted=(directions&(128>>i))!=0;
}
-(void)viewDidLayoutSubviews{
    [super viewDidLayoutSubviews];
    CGRect bounds=self.view.bounds,safe=self.view.safeAreaLayoutGuide.layoutFrame;
    CGFloat mid=CGRectGetMidX(bounds),h=CGRectGetHeight(bounds),w=MIN(h*ASPECT,CGRectGetWidth(bounds));
    screen.frame=fit?CGRectMake(mid-w/2,0,w,h):bounds;
    caption.frame=CGRectMake(mid-130,h/2-20,260,40);
    CGFloat d=MIN(MIN(h*.16,CGRectGetWidth(safe)*.091),70)*(sizePreset==1?.85:sizePreset==2?1.12:1);
    CGFloat low=CGRectGetMaxY(safe)-d*1.60-10;
    CGFloat left=CGRectGetMinX(safe)+d*1.58+6,right=CGRectGetMaxX(safe)-d*1.58-6;
    pad.frame=CGRectMake(left-1.5*d,low-1.5*d,3*d,3*d);pad.hidden=hidden;
    for(int i=0;i<12;i++){
        UIButton *k=keys[i]; CGFloat x=right,y=low,bw=d,bh=d;
        if(i==0)y+=.83*d;
        if(i==1)x-=.86*d;
        if(i==11)x+=.86*d;
        if(i==10)y-=.83*d;
        if(i==2||i==3){x=mid+(i==2?-47:47);y=CGRectGetMaxY(safe)-25;bw=82;bh=38;}
        if(i>=4&&i<=7){x=left+(i==6?-d:i==7?d:0);y=low+(i==4?-d:i==5?d:0);bw=bh=d*.92;}
        if(i==8||i==9){x=i==8?CGRectGetMaxX(safe)-27:CGRectGetMinX(safe)+27;y=CGRectGetMinY(safe)+29;bw=bh=42;}
        k.bounds=CGRectMake(0,0,bw,bh);k.center=CGPointMake(x,y);
        k.layer.cornerRadius=i>=4&&i<=7?bh*.26:bh/2;
        k.alpha=i==8?.62:opacity==1?.33:opacity==2?.88:.57;
        k.hidden=hidden&&i!=8;
    }
}
-(void)stop:(BOOL)value{
    paused=value;last=0;credit=0;
    [keys[9] setTitle:paused?@"▶":@"Ⅱ" forState:UIControlStateNormal];
    if(paused){directions=0;[speaker stop];[engine pause];}
    else if([engine startAndReturnError:nil])[speaker play];
}
-(void)background:(NSNotification*)note{[self stop:YES];}
-(void)boot{
    [self stop:YES];fault=0;rate=begin_game();run=NO;
    keys[10].layer.borderColor=UIColor.whiteColor.CGColor;
    caption.hidden=rate!=0;caption.text=@"START ERROR";
    if(rate)[self stop:NO];
}
-(void)action:(UIButton*)sender{
    if(sender.tag==9){if(!fault)[self stop:!paused];return;}
    if(sender.tag==10){run=!run;keys[10].layer.borderColor=(run?UIColor.yellowColor:UIColor.whiteColor).CGColor;return;}
    [self stop:YES];
    UIAlertController *menu=[UIAlertController alertControllerWithTitle:@"التحكم" message:@"× و ○ للقفز   •   □ للركض   •   △ لتثبيت الركض" preferredStyle:UIAlertControllerStyleAlert];
    NSArray *actions=@[fit?@"ملء الشاشة":RATIO, @"تغيير الشفافية", @"تغيير حجم الأزرار",hidden?@"إظهار الأزرار":@"إخفاء الأزرار",@"إعادة اللعبة",@"حفظ التقدم",@"استرجاع الحفظ",@"متابعة"];
    for(NSInteger i=0;i<actions.count;i++){
        [menu addAction:[UIAlertAction actionWithTitle:actions[i] style:i==4?UIAlertActionStyleDestructive:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
            if(i==5||i==6){
                NSString *folder=NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,NSUserDomainMask,YES).firstObject;
                [NSFileManager.defaultManager createDirectoryAtPath:folder withIntermediateDirectories:YES attributes:nil error:nil];
                const char *path=[folder stringByAppendingPathComponent:@"slot1.state"].fileSystemRepresentation;
                char error[256]={0};
                BOOL ok=self->rate&&path&&(i==5?(!fault&&cyc_state_save_file(path,error,sizeof error)):cyc_state_load_file(path,error,sizeof error));
                if(ok&&i==6){fault=0;self->caption.hidden=YES;self->credit=0;self->last=0;}
                NSString *msg=ok?(i==5?@"تم حفظ التقدم":@"تم استرجاع الحفظ"):(i==5?@"تعذّر الحفظ":@"لا يوجد حفظ متوافق");
                UIAlertController *result=[UIAlertController alertControllerWithTitle:msg message:nil preferredStyle:UIAlertControllerStyleAlert];
                [result addAction:[UIAlertAction actionWithTitle:@"حسنًا" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){if(!fault&&self->rate)[self stop:NO];}]];
                [self presentViewController:result animated:YES completion:nil];return;
            }
            if(i==4){[self boot];return;}
            if(i==0)self->fit=!self->fit;
            if(i==1)self->opacity=(self->opacity+1)%3;
            if(i==2)self->sizePreset=(self->sizePreset+1)%3;
            if(i==3)self->hidden=!self->hidden;
            NSUserDefaults *p=NSUserDefaults.standardUserDefaults;
            [p setBool:self->fit forKey:@"fit"];[p setInteger:self->opacity forKey:@"opacity"];[p setInteger:self->sizePreset forKey:@"size"];
            [self.view setNeedsLayout];
            if(!fault)[self stop:NO];
        }]];
    }
    [self presentViewController:menu animated:YES completion:nil];
}
-(void)draw:(CADisplayLink*)link{
    GCExtendedGamepad *g=nil;
    for(GCController *controller in GCController.controllers)if((g=controller.extendedGamepad))break;
    if(connected!=(g!=nil)){
        connected=g!=nil;hidden=connected;directions=0;run=NO;
        for(UIButton *key in keys)key.highlighted=NO;
        keys[10].layer.borderColor=UIColor.whiteColor.CGColor;
        [self.view setNeedsLayout];
    }
    if(paused||!rate)return;
    credit+=last?MIN(.05,link.timestamp-last)*rate:1;
    last=link.timestamp;if(credit<.99999)return;
    uint8_t b=directions|(run?64:0);if(keys[11].highlighted)b|=128;for(int i=0;i<4;i++)if(keys[i].highlighted)b|=128>>i;

    if(g){
        if(g.buttonA.pressed)b|=128;if(g.buttonX.pressed)b|=64;
        if(g.leftShoulder.pressed)b|=32;if(g.buttonMenu.pressed)b|=16;
        if(g.dpad.up.pressed||g.leftThumbstick.yAxis.value>.5)b|=8;
        if(g.dpad.down.pressed||g.leftThumbstick.yAxis.value<-.5)b|=4;
        if(g.dpad.left.pressed||g.leftThumbstick.xAxis.value<-.5)b|=2;
        if(g.dpad.right.pressed||g.leftThumbstick.xAxis.value>.5)b|=1;
    }
    const uint32_t *pixels=NULL;
    while(credit>=.99999){
        credit-=1;
        int16_t sound[2048];size_t n=0;
        pixels=studio_frame(b,sound,&n);
        if(fault){caption.hidden=NO;[self stop:YES];caption.text=[NSString stringWithFormat:@"CODE %04X",fault-1];return;}
        if(n && engine.running && speaker.playing){
            AVAudioPCMBuffer *buf=[[AVAudioPCMBuffer alloc] initWithPCMFormat:format frameCapacity:(unsigned)n];
            buf.frameLength=(unsigned)n;
            for(size_t k=0;k<n;k++)buf.floatChannelData[0][k]=sound[k]/32768.f;
            [speaker scheduleBuffer:buf completionHandler:nil];
        }
    }
    if(!pixels)return;
    CFDataRef data=CFDataCreate(NULL,(const UInt8*)pixels,WIDTH*HEIGHT*4);
    CGDataProviderRef provider=CGDataProviderCreateWithCFData(data);
    CGColorSpaceRef colors=CGColorSpaceCreateDeviceRGB();
    CGImageRef image=CGImageCreate(WIDTH,HEIGHT,8,32,WIDTH*4,colors,kCGBitmapByteOrder32Little|kCGImageAlphaNoneSkipFirst,provider,NULL,false,kCGRenderingIntentDefault);
    screen.image=[UIImage imageWithCGImage:image];
    CGImageRelease(image);CGColorSpaceRelease(colors);CGDataProviderRelease(provider);CFRelease(data);
}
@end
@interface App : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation App
-(BOOL)application:(UIApplication*)app didFinishLaunchingWithOptions:(NSDictionary*)options{
    self.window=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.rootViewController=[Console new];[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass(App.class));}}
