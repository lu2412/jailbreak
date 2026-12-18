// v3.3 老式 Today 小组件（PIN 同款路）：负一屏专用，iOS 14-17 有效，
// iOS 18 起系统移除老式 Today 扩展（27 机上不会出现，桌面走 WidgetKit 版）。
// 关键区别：Today 扩展是活的 UIKit 视图，点按直接
// [extensionContext openURL:目标] 跳别的 App，不经主 App、不闪。
// WidgetKit 版做不到这点（Link 必交主 App），所以两版并存：
// 负一屏用这个直跳，桌面用 WidgetKit 网格。
// 不 import NotificationCenter 头（新 SDK 可能已删）：NCWidgetProviding
// 是可选协议，系统按 selector 认方法；widgetLargestAvailableDisplayMode
// 用自声明 category + weak link NotificationCenter，运行时照常生效。
#import <UIKit/UIKit.h>

typedef NS_ENUM(NSUInteger, PinNCUpdateResult) {
    PinNCUpdateResultNewData = 0,
    PinNCUpdateResultNoData = 1,
    PinNCUpdateResultFailed = 2,
};
typedef NS_ENUM(NSInteger, PinNCWidgetDisplayMode) {
    PinNCWidgetDisplayModeCompact = 0,
    PinNCWidgetDisplayModeExpanded = 1,
};

@interface NSExtensionContext (PinNCWidgetAdditions)
@property (nonatomic, assign) PinNCWidgetDisplayMode widgetLargestAvailableDisplayMode;
@property (nonatomic, assign, readonly) PinNCWidgetDisplayMode widgetActiveDisplayMode;
@end

static UIColor *PinHexColor(NSString *hex) {
    unsigned v = 0;
    [[NSScanner scannerWithString:hex ?: @"8E8E93"] scanHexInt:&v];
    return [UIColor colorWithRed:((v >> 16) & 0xff) / 255.0
                           green:((v >> 8) & 0xff) / 255.0
                            blue:(v & 0xff) / 255.0 alpha:1];
}

@interface PinTodayViewController : UIViewController
@property (nonatomic, strong) NSArray<NSDictionary *> *actions;
@property (nonatomic, strong) NSMutableArray<UIButton *> *cells;
@property (nonatomic, assign) BOOL expanded;
@end

@implementation PinTodayViewController

// 与主 App/WidgetKit 同一份数据：App Group pin_actions_v1，只含已添加
- (NSArray<NSDictionary *> *)loadActions {
    NSUserDefaults *g = [[NSUserDefaults alloc] initWithSuiteName:@"group.com.donk.pinwidget"];
    NSData *d = [g dataForKey:@"pin_actions_v1"];
    if (d) {
        id list = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
        // v3.4：空数组=用户删空了，返回空（显示添加提示），不回默认 8 个
        if ([list isKindOfClass:[NSArray class]]) {
            NSMutableArray *out = [NSMutableArray array];
            for (id a in list) {
                if (![a isKindOfClass:[NSDictionary class]]) continue;
                id inW = a[@"inWidget"];
                if ([inW isKindOfClass:[NSNumber class]] && ![inW boolValue]) continue;
                [out addObject:a];
            }
            return out;
        }
    }
    // 无存档/App Group 被签名去掉：默认 8 个照样能直跳，不空白
    return @[
        @{@"name": @"微信", @"url": @"weixin://", @"symbol": @"message.fill", @"color": @"07C160"},
        @{@"name": @"支付宝", @"url": @"alipays://", @"symbol": @"yensign.circle.fill", @"color": @"1677FF"},
        @{@"name": @"扫一扫", @"url": @"alipays://platformapi/startapp?saId=10000007", @"symbol": @"qrcode.viewfinder", @"color": @"FF9500"},
        @{@"name": @"淘宝", @"url": @"taobao://", @"symbol": @"bag.fill", @"color": @"FF5000"},
        @{@"name": @"抖音", @"url": @"snssdk1128://", @"symbol": @"music.note", @"color": @"161823"},
        @{@"name": @"小红书", @"url": @"xhsdiscover://", @"symbol": @"book.fill", @"color": @"FF2D55"},
        @{@"name": @"设置", @"url": @"App-Prefs://", @"symbol": @"gearshape.fill", @"color": @"8E8E93"},
        @{@"name": @"相机", @"url": @"camera://", @"symbol": @"camera.fill", @"color": @"007AFF"},
    ];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;
    self.cells = [NSMutableArray array];
    if ([self.extensionContext respondsToSelector:@selector(setWidgetLargestAvailableDisplayMode:)]) {
        self.extensionContext.widgetLargestAvailableDisplayMode = PinNCWidgetDisplayModeExpanded;
    }
    [self reload];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reload]; // 每次滑到负一屏读最新动作/顺序
}

// NCWidgetProviding 可选方法（系统按 selector 调，不需声明协议）
- (void)widgetPerformUpdateWithCompletionHandler:(void (^)(PinNCUpdateResult))completionHandler {
    [self reload];
    if (completionHandler) completionHandler(PinNCUpdateResultNewData);
}

- (void)widgetActiveDisplayModeDidChange:(PinNCWidgetDisplayMode)activeDisplayMode
                       withMaximumSize:(CGSize)maxSize {
    self.expanded = (activeDisplayMode == PinNCWidgetDisplayModeExpanded);
    [self reload];
}

- (NSInteger)visibleCount {
    NSInteger limit = self.expanded ? 20 : 10; // 收起 2 行、展开 4 行，五列
    return MIN((NSInteger)self.actions.count, limit);
}

- (void)reload {
    self.actions = [self loadActions];
    for (UIButton *b in self.cells) [b removeFromSuperview];
    [self.cells removeAllObjects];
    NSInteger n = [self visibleCount];
    if (n == 0) {
        UILabel *l = [[UILabel alloc] init];
        l.text = @"打开「快捷跳转」添加动作";
        l.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        l.textColor = UIColor.labelColor;
        l.textAlignment = NSTextAlignmentCenter;
        l.tag = 999;
        [self.view addSubview:l];
        [self.cells addObject:(UIButton *)l];
    }
    for (NSInteger i = 0; i < n; i++) {
        NSDictionary *a = self.actions[i];
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.tag = i;
        [b addTarget:self action:@selector(tap:) forControlEvents:UIControlEventTouchUpInside];
        UIImageView *iv = [[UIImageView alloc] init];
        iv.tag = 1;
        iv.contentMode = UIViewContentModeScaleAspectFill;
        iv.clipsToBounds = YES;
        iv.layer.cornerRadius = 10;
        iv.backgroundColor = PinHexColor(a[@"color"]);
        NSString *b64 = a[@"icon"];
        UIImage *custom = nil;
        if ([b64 isKindOfClass:[NSString class]] && b64.length) {
            NSData *d = [[NSData alloc] initWithBase64EncodedString:b64 options:0];
            if (d) custom = [UIImage imageWithData:d];
        }
        if (custom) {
            iv.image = custom;
        } else {
            UIImage *sym = [UIImage systemImageNamed:a[@"symbol"] ?: @"bolt.fill"];
            iv.image = [sym imageWithTintColor:UIColor.whiteColor
                                 renderingMode:UIImageRenderingModeAlwaysOriginal];
            iv.contentMode = UIViewContentModeCenter;
        }
        [b addSubview:iv];
        UILabel *l = [[UILabel alloc] init];
        l.tag = 2;
        l.text = a[@"name"];
        l.font = [UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
        l.textColor = UIColor.labelColor;
        l.textAlignment = NSTextAlignmentCenter;
        l.lineBreakMode = NSLineBreakByTruncatingTail;
        [b addSubview:l];
        [self.view addSubview:b];
        [self.cells addObject:b];
    }
    NSInteger rows = MAX(1, (n + 4) / 5);
    self.preferredContentSize = CGSizeMake(0, rows * 54 + 4);
    [self.view setNeedsLayout];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    if (w <= 0) return;
    CGFloat cellW = w / 5.0;
    for (UIButton *b in self.cells) {
        if (b.tag == 999) { b.frame = self.view.bounds; continue; }
        NSInteger i = b.tag;
        b.frame = CGRectMake((i % 5) * cellW, (i / 5) * 54 + 2, cellW, 52);
        UIImageView *iv = [b viewWithTag:1];
        iv.frame = CGRectMake((cellW - 36) / 2, 0, 36, 36);
        UILabel *l = [b viewWithTag:2];
        l.frame = CGRectMake(2, 38, cellW - 4, 13);
    }
}

// 直跳本体：扩展直接让系统开目标 URL，不回主 App
- (void)tap:(UIButton *)sender {
    if (sender.tag < 0 || sender.tag >= (NSInteger)self.actions.count) return;
    NSString *s = self.actions[sender.tag][@"url"];
    NSURL *url = [NSURL URLWithString:s ?: @""];
    if (!url) return;
    [self.extensionContext openURL:url completionHandler:nil];
}

@end
