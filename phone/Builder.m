#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include "writer.h"
#include "offset.h"
static UIColor *color(unsigned c){return [UIColor colorWithRed:(c>>16)/255. green:((c>>8)&255)/255. blue:(c&255)/255. alpha:1];}
@interface Builder : UIViewController<UIDocumentPickerDelegate>{
 UITextField *titleField;
 UILabel *info,*feedback;
 UIButton *export;
 NSData *cart;
}
@end
@implementation Builder
-(UILabel*)label:(NSString*)text size:(CGFloat)s tint:(unsigned)t{
 UILabel *l=[UILabel new];l.text=text;l.numberOfLines=0;l.textColor=color(t);
 l.textAlignment=NSTextAlignmentRight;l.font=[UIFont systemFontOfSize:s weight:UIFontWeightSemibold];return l;
}
-(UIButton*)button:(NSString*)text tag:(int)tag{
 UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.tag=tag;
 b.backgroundColor=color(tag?0x75f4c1:0x202f48);
 [b setTitleColor:color(tag?0x082426:0xf4f8ff) forState:UIControlStateNormal];
 b.titleLabel.font=[UIFont systemFontOfSize:17 weight:UIFontWeightBold];
 b.layer.cornerRadius=16;[b setTitle:text forState:UIControlStateNormal];
 [b.heightAnchor constraintEqualToConstant:56].active=YES;
 [b addTarget:self action:@selector(press:) forControlEvents:UIControlEventTouchUpInside];return b;
}
-(void)viewDidLoad{
 [super viewDidLoad];self.view.backgroundColor=color(0x0b1221);
 UIScrollView *scroll=[UIScrollView new];scroll.frame=self.view.bounds;
 scroll.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
 scroll.delaysContentTouches=NO;scroll.keyboardDismissMode=UIScrollViewKeyboardDismissModeOnDrag;[self.view addSubview:scroll];
 UILabel *tag=[self label:@"PORT KIT    /    NES" size:14 tint:0x75f4c1];tag.textAlignment=NSTextAlignmentLeft;
 info=[self label:@"اختر NES أو ZIP، أو شاركه من تطبيق الملفات إلى Port Kit." size:16 tint:0xafc3dc];
 titleField=[UITextField new];titleField.backgroundColor=color(0x182338);titleField.layer.cornerRadius=14;
 titleField.textAlignment=NSTextAlignmentCenter;titleField.textColor=UIColor.whiteColor;
 titleField.font=[UIFont systemFontOfSize:19 weight:UIFontWeightSemibold];
 titleField.returnKeyType=UIReturnKeyDone;titleField.clearButtonMode=UITextFieldViewModeWhileEditing;
 [titleField addTarget:self action:@selector(done) forControlEvents:UIControlEventEditingDidEndOnExit];
 [titleField.heightAnchor constraintEqualToConstant:54].active=YES;
 export=[self button:@"إنشاء ومشاركة IPA" tag:1];export.enabled=NO;export.alpha=.42;
 feedback=[self label:@"التحويل محلي على جهازك. وقّع كل لعبة قبل تثبيتها." size:14 tint:0x9db4d3];
 UIStackView *v=[[UIStackView alloc] initWithArrangedSubviews:@[tag,[self label:@"حوّل لعبتك" size:35 tint:0xffffff],[self label:@"ملف IPA مستقل لكل لعبة NES متوافقة" size:16 tint:0xb1c2d7],[self button:@"اختيار اللعبة من الملفات" tag:0],info,[self label:@"اسم اللعبة على الشاشة الرئيسية" size:14 tint:0x75f4c1],titleField,export,feedback,[self label:@"NROM  •  UxROM  •  CNROM  •  AxROM  •  GxROM" size:12 tint:0x92a6c1]]];
 v.spacing=19;v.axis=UILayoutConstraintAxisVertical;v.translatesAutoresizingMaskIntoConstraints=NO;[scroll addSubview:v];
 [NSLayoutConstraint activateConstraints:@[[v.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:28],[v.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:22],[v.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-22],[v.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-44],[v.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-330]]];
}
-(void)done{[titleField resignFirstResponder];}
-(void)press:(UIButton*)button{
 [self done];
 if(!button.tag){
    NSMutableArray *types=[NSMutableArray arrayWithObjects:UTTypeItem,UTTypeData,UTTypeZIP,nil];
    UTType *nes=[UTType typeWithFilenameExtension:@"nes"];
    if(nes)[types addObject:nes];
    UIDocumentPickerViewController *p=[[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:YES];
    p.allowsMultipleSelection=NO;p.modalPresentationStyle=UIModalPresentationFullScreen;
    p.delegate=self;[self presentViewController:p animated:YES completion:nil];return;
 }
 NSString *name=[titleField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
 if(name.length<1||name.length>50){feedback.text=@"اكتب اسمًا من حرف إلى 50 حرفًا.";return;}
 NSBundle *bundle=NSBundle.mainBundle;
 NSMutableData *exe=[NSMutableData dataWithContentsOfFile:[bundle pathForResource:@"runtime" ofType:@"dat"]];
 if(!exe||!compileGame(exe.mutableBytes,exe.length,SLOT_OFFSET,cart.bytes,cart.length)){feedback.text=@"تعذر بناء اللعبة. تحقق من ملفات التطبيق.";return;}
 NSMutableDictionary *meta=[NSMutableDictionary dictionaryWithContentsOfFile:[bundle pathForResource:@"title" ofType:@"plist"]];
 if(!meta){feedback.text=@"بيانات القالب ناقصة.";return;}
 meta[@"CFBundleDisplayName"]=name;
 unsigned ident=(unsigned)crc32(0,cart.bytes,cart.length);
 meta[@"CFBundleIdentifier"]=[NSString stringWithFormat:@"com.mohaalajmi.port.g%08x",ident];
 NSData *plist=[NSPropertyListSerialization dataWithPropertyList:meta format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
 if(!plist){feedback.text=@"تعذر حفظ اسم اللعبة.";return;}
 NSArray *paths=@[@"Game",@"Info.plist",@"Game.bin",@"Icon60@2x.png",@"Icon60@3x.png",@"NESRecomp-LICENSE.txt",@"TriCNES-LICENSE.txt",@"emu2413-LICENSE.txt"];
 __attribute__((objc_precise_lifetime)) NSMutableArray *files=[@[exe,plist,cart] mutableCopy];__attribute__((objc_precise_lifetime)) NSMutableArray *names=[NSMutableArray array];
 Item items[8]={0};
 for(int i=0;i<8;i++){
    if(i>=3){
      NSData *data;
      if(i<5){
        CGFloat edge=i==3?120:180;
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(edge,edge),YES,1);
        [color(0x102134) setFill];UIRectFill(CGRectMake(0,0,edge,edge));
        NSString *first=[[name substringWithRange:[name rangeOfComposedCharacterSequenceAtIndex:0]] uppercaseString];
        NSDictionary *attrs=@{NSFontAttributeName:[UIFont boldSystemFontOfSize:edge*.56],NSForegroundColorAttributeName:color(0x75f4c1)};
        CGSize s=[first sizeWithAttributes:attrs];
        [first drawAtPoint:CGPointMake((edge-s.width)/2,(edge-s.height)/2) withAttributes:attrs];
        data=UIImagePNGRepresentation(UIGraphicsGetImageFromCurrentImageContext());UIGraphicsEndImageContext();
      }else data=[NSData dataWithContentsOfFile:[bundle.bundlePath stringByAppendingPathComponent:paths[i]]];
      if(!data){feedback.text=@"أحد ملفات التصدير مفقود.";return;}
      [files addObject:data];
    }
    NSString *path=[@"Payload/Game.app/" stringByAppendingString:paths[i]];
    [names addObject:path];NSData *data=files[i];
    items[i]=(Item){path.UTF8String,data.bytes,data.length,0,0};
 }
 NSMutableData *z=[NSMutableData dataWithLength:4194304];
 size_t length=archive(z.mutableBytes,z.length,items,8);
 (void)files.count;(void)names.count;
 if(!length){feedback.text=@"تعذّر تجميع الملف.";return;}
 z.length=length;
 NSString *clean=[[name componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"/\\:\n\r"]] componentsJoinedByString:@"-"];
 NSURL *url=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[clean stringByAppendingString:@".ipa"]]];
 if(![z writeToURL:url atomically:YES]){feedback.text=@"تعذّر حفظ الملف.";return;}
 feedback.text=@"تم إنشاء اللعبة. اختر حفظ في الملفات ثم وقّع ملف IPA.";
 UIActivityViewController *share=[[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
 share.popoverPresentationController.sourceView=button;share.popoverPresentationController.sourceRect=button.bounds;
 [self presentViewController:share animated:YES completion:nil];
}
-(void)documentPicker:(UIDocumentPickerViewController*)p didPickDocumentsAtURLs:(NSArray<NSURL*>*)urls{
 if(urls.firstObject)[self importGame:urls.firstObject];
}
-(void)importGame:(NSURL*)url{
 [self loadViewIfNeeded];
 BOOL scoped=[url startAccessingSecurityScopedResource];
 NSNumber *size=nil;[url getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
 NSMutableData *bytes=[NSMutableData data];
 if(!size||size.unsignedLongLongValue<=4194304){
    NSInputStream *stream=[NSInputStream inputStreamWithURL:url];
    [stream open];uint8_t buf[16384];NSInteger got=0;
    while(bytes.length<=4194304 && (got=[stream read:buf maxLength:sizeof buf])>0)[bytes appendBytes:buf length:got];
    if(got<0)bytes.length=0;
    [stream close];
 }
 NSData *data=bytes.length<=4194304?bytes:nil;
 if(scoped)[url stopAccessingSecurityScopedResource];
 BOOL zip=data.length>=4&&rd(data.bytes)==0x04034b50;
 if(zip){
    NSMutableData *raw=[NSMutableData dataWithLength:MAX_GAME];size_t len=extract(data.bytes,data.length,raw.mutableBytes);
    raw.length=len;data=raw;
 }
 BOOL ok=valid(data.bytes,data.length);cart=ok?data:nil;
 export.enabled=ok;export.alpha=ok?1:.42;
 titleField.text=ok?url.lastPathComponent.stringByDeletingPathExtension:@"";
 if(zip&&!data.length){info.text=@"تعذّر فك الضغط";feedback.text=@"استخدم ZIP بدون كلمة مرور يحتوي على ملف NES واحد فقط.";return;}
 if(!data.length){info.text=@"تعذّرت قراءة الملف";feedback.text=@"نزّل الملف على الجهاز أولًا وتأكد أن حجمه لا يتجاوز 4 MB.";return;}
 const unsigned char *h=data.bytes;
 if(data.length<16||memcmp(h,"NES\032",4)){info.text=@"هذا الملف ليس بصيغة NES";feedback.text=@"اختر ملف NES أو ZIP.";return;}
 unsigned m=mapper(h);const char *kind=board(m);
 info.text=[NSString stringWithFormat:@"%s  •  Mapper %u  •  %@\nPRG %u KB    CHR %u KB",kind?kind:"Unknown",m,((h[7]&8?h[12]:h[9])&1)?@"PAL":@"NTSC",h[4]*16,h[5]*8];
 if(!ok){
   if(!kind)feedback.text=@"هذا النوع غير مدعوم في الإصدار الحالي.";
   else if(h[6]&14)feedback.text=@"الملف يتطلب بطارية حفظ أو Trainer أو أربع شاشات.";
   else if(data.length!=16u+h[4]*16384u+h[5]*8192u)feedback.text=@"الحجم الفعلي للملف لا يطابق بياناته.";
   else feedback.text=@"إصدار اللوحة أو التوقيت أو حجم الذاكرة غير مدعوم.";
   return;
 }
 feedback.text=@"جاهز للتحويل. بعض الألعاب تستخدم كودًا في الذاكرة قد لا يعمل.";
}
@end
@interface App:UIResponder<UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation App
-(BOOL)application:(UIApplication*)app openURL:(NSURL*)url options:(NSDictionary*)options{
 if(!url.isFileURL)return NO;
 [(Builder*)self.window.rootViewController importGame:url];return YES;
}
-(BOOL)application:(UIApplication*)a didFinishLaunchingWithOptions:(NSDictionary*)o{
 self.window=[[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];self.window.rootViewController=[Builder new];[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass(App.class));}}
