// DesignTokens.h — Corner Nook 统一 Token（唯一真源，见项目根 DESIGN.md）
// 来源 https://stringers.io/styles/cards/corner-nook.md
// 主 App（ObjC）直接用本文件；小组件 Swift 侧 CN 枚举镜像同一数值，改值先改这里再同步。
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

// 颜色：浅/深双值动态色，不写死、不锁外观
static inline UIColor *CNColor(unsigned light, unsigned dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
        unsigned v = t.userInterfaceStyle == UIUserInterfaceStyleDark ? dark : light;
        return [UIColor colorWithRed:((v>>16)&0xff)/255.0 green:((v>>8)&0xff)/255.0 blue:(v&0xff)/255.0 alpha:1];
    }];
}
static inline UIColor *CNCNCanvas(void)    { return CNColor(0xF3F1FA, 0x0D0B18); } // 冷雾灰画布，唯一背景
static inline UIColor *CNCNSurface(void)   { return CNColor(0xFFFFFF, 0x1B1E23); } // 无边框白面
static inline UIColor *CNCNWell(void)      { return CNColor(0xE1E4EA, 0x262A31); } // 画布上的凹槽
static inline UIColor *CNCNHairline(void)  { return CNColor(0xD9DCE3, 0x2F343C); } // 只给环/虚线，永不作卡边框
static inline UIColor *CNCNInk(void)       { return CNColor(0x15171C, 0xF3F4F6); } // 标题/数字/选中/墨盘
static inline UIColor *CNCNText(void)      { return CNColor(0x2A2D34, 0xDFE1E6); } // 句子正文
static inline UIColor *CNCNSecondary(void) { return CNColor(0x6A6F7A, 0x9499A3); } // 眉题/时间/副标
static inline UIColor *CNCNTertiary(void)  { return CNColor(0xA3A8B2, 0x636872); } // 未选/占位
static inline UIColor *CNCNAccent(void)    { return CNColor(0x6C4CF1, 0x9D86FF); } // 番茄：只给新/活/你的动作，每屏≤3
static inline UIColor *CNCNAccentSoft(void){ return CNColor(0xE9E4FF, 0x2A2150); } // 番茄软底，只给已点反应

// 圆角（continuous）：重圆角 26–34
static const CGFloat CNRadiusHero = 34;   // photo-hero
static const CGFloat CNRadiusCard = 30;   // card / photo
static const CGFloat CNRadiusTile = 26;   // tile / photo-small
static const CGFloat CNRadiusNook = 20;   // nook 咬口圆角
// 间距
static const CGFloat CNMargin = 20;       // 屏边距
static const CGFloat CNNookGap = 7;       // 咬口内胶囊四周画布间隙
static const CGFloat CNCardPadding = 16;
static const CGFloat CNCardGap = 10;
static const CGFloat CNSectionGap = 22;
static const CGFloat CNDockHeight = 64;   // 分离悬浮 dock / 墨盘直径
static const CGFloat CNAuthorPillW = 146; // 咬口内白胶囊
static const CGFloat CNAuthorPillH = 44;

// 字体：命名用 SF Rounded 重字重，句子用 SF Pro medium
static inline UIFont *CNRounded(CGFloat size, UIFontWeight w) {
    UIFont *f = [UIFont systemFontOfSize:size weight:w];
    UIFontDescriptor *d = [f.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
    return d ? [UIFont fontWithDescriptor:d size:size] : f;
}
static inline UIFont *CNFontDisplay(void)   { return CNRounded(34, UIFontWeightHeavy); }   // 800
static inline UIFont *CNFontDayHead(void)   { return CNRounded(21, UIFontWeightBold); }    // 700
static inline UIFont *CNFontCardTitle(void) { return CNRounded(17, UIFontWeightBold); }
static inline UIFont *CNFontPillName(void)  { return CNRounded(14.5, UIFontWeightBold); }
static inline UIFont *CNFontEyebrow(void)   { return CNRounded(13.5, UIFontWeightBold); }
static inline UIFont *CNFontChip(void)      { return CNRounded(12.5, UIFontWeightBold); }
static inline UIFont *CNFontBody(void)      { return [UIFont systemFontOfSize:15.5 weight:UIFontWeightMedium]; }
static inline UIFont *CNFontMeta(void)      { return [UIFont systemFontOfSize:13 weight:UIFontWeightMedium]; }

// 无边框白面卡：无描边、无阴影，靠雾灰/白阶梯分离（铁律）
static inline UIView *CNCard(CGRect frame, CGFloat radius) {
    UIView *v = [[UIView alloc] initWithFrame:frame];
    v.backgroundColor = CNCNSurface();
    v.layer.cornerRadius = radius;
    v.layer.cornerCurve = kCACornerCurveContinuous;
    return v;
}
// 液态玻璃层：iOS 26+ 真 UIGlassEffect（动态类，旧 SDK 也能编），以下 ultraThin 回退。
// 只给悬浮层（dock/玻璃 chip/悬浮钮），不玻璃叠玻璃；静态面板 interactive=NO。
static inline UIVisualEffectView *CNGlass(CGRect frame, CGFloat radius, BOOL interactive) {
    UIVisualEffectView *g = [[UIVisualEffectView alloc] initWithFrame:frame];
    Class glassCls = NSClassFromString(@"UIGlassEffect");
    if (glassCls && !UIAccessibilityIsReduceTransparencyEnabled()) {
        // effectWithStyle: 枚举参数不能 performSelector 传，用 objc_msgSend
        id e = ((id (*)(id, SEL, NSInteger))objc_msgSend)(glassCls, @selector(effectWithStyle:), 0); // Regular
        if (e) {
            [e setValue:@(interactive) forKey:@"interactive"];
            g.effect = e;
            Class cc = NSClassFromString(@"UICornerConfiguration");
            Class cr = NSClassFromString(@"UICornerRadius");
            if (cc && cr) {
                id r = ((id (*)(id, SEL, CGFloat))objc_msgSend)(cr, @selector(fixedRadius:), radius);
                id cfg = ((id (*)(id, SEL, id))objc_msgSend)(cc, @selector(configurationWithUniformRadius:), r);
                if (cfg) [g setValue:cfg forKey:@"cornerConfiguration"];
            }
            return g;
        }
    }
    g.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterial];
    g.layer.cornerRadius = radius;
    g.layer.cornerCurve = kCACornerCurveContinuous;
    g.clipsToBounds = YES;
    return g;
}
