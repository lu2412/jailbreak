#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <unistd.h>
#import <signal.h>
#import "DesignTokens.h" // Corner Nook 统一 Token（DESIGN.md）

static NSString *const kGroup = @"group.com.donk.pinwidget";
static NSString *const kKey = @"pin_actions_v1";

static NSArray *PinDefaults(void) {
    return @[
        @{@"id":@"1",@"name":@"微信",@"url":@"weixin://",@"symbol":@"message.fill",@"color":@"07C160"},
        @{@"id":@"2",@"name":@"支付宝",@"url":@"alipays://",@"symbol":@"yensign.circle.fill",@"color":@"1677FF"},
        @{@"id":@"3",@"name":@"扫一扫",@"url":@"alipays://platformapi/startapp?saId=10000007",@"symbol":@"qrcode.viewfinder",@"color":@"FF9500"},
        @{@"id":@"4",@"name":@"淘宝",@"url":@"taobao://",@"symbol":@"bag.fill",@"color":@"FF5000"},
        @{@"id":@"5",@"name":@"抖音",@"url":@"snssdk1128://",@"symbol":@"music.note",@"color":@"161823"},
        @{@"id":@"6",@"name":@"小红书",@"url":@"xhsdiscover://",@"symbol":@"book.fill",@"color":@"FF2D55"},
        @{@"id":@"7",@"name":@"设置",@"url":@"App-Prefs://",@"symbol":@"gearshape.fill",@"color":@"8E8E93"},
        @{@"id":@"8",@"name":@"相机",@"url":@"camera://",@"symbol":@"camera.fill",@"color":@"007AFF"},
    ];
}
// v3.6 预设：用户仓库 lu2412/repo 导航站 links.js 里的网址（https
// 为主，桌面小组件走 OpenURLIntent 直开 Safari 不回主 App）。
// 默认不进小组件（inWidget=NO），列表里绿色 + 添加；只补一次，
// 删掉后不再冒（pin_presets_v36 标记）。
static NSArray *PinPresets(void) {
    return @[
        @{@"id":@"preset-repo",@"name":@"我的源仓库",@"url":@"https://github.com/lu2412/repo",@"symbol":@"shippingbox.fill",@"color":@"24292F",@"inWidget":@NO},
        @{@"id":@"preset-sileo",@"name":@"跳转Sileo",@"url":@"sileo://source/https://lu2412.github.io/repo/",@"symbol":@"puzzlepiece.extension.fill",@"color":@"2FB9A8",@"inWidget":@NO},
        @{@"id":@"preset-cf",@"name":@"Cloudflare",@"url":@"https://dash.cloudflare.com",@"symbol":@"cloud.fill",@"color":@"F48120",@"inWidget":@NO},
        @{@"id":@"preset-node",@"name":@"节点后台",@"url":@"https://node.lidahai.dpdns.org/admin",@"symbol":@"bolt.fill",@"color":@"FF9500",@"inWidget":@NO},
        @{@"id":@"preset-cfnode",@"name":@"我的cf机场",@"url":@"https://dahai-4tw.pages.dev/admin",@"symbol":@"paperplane.fill",@"color":@"007AFF",@"inWidget":@NO},
        @{@"id":@"preset-hnekoc",@"name":@"Hnekoc",@"url":@"https://bb1.hhneko.xyz/#/",@"symbol":@"paperplane.fill",@"color":@"5856D6",@"inWidget":@NO},
        @{@"id":@"preset-kitty",@"name":@"kitty机场",@"url":@"https://kitty.fo/login?redirect=%2Fdashboard",@"symbol":@"cat.fill",@"color":@"FF2D55",@"inWidget":@NO},
        @{@"id":@"preset-sms",@"name":@"短信接码",@"url":@"https://www.freereceivesms.com",@"symbol":@"message.fill",@"color":@"34C759",@"inWidget":@NO},
        @{@"id":@"preset-icon",@"name":@"App Store图标",@"url":@"https://icon.yukonga.top",@"symbol":@"app.badge.fill",@"color":@"0A84FF",@"inWidget":@NO},
        @{@"id":@"preset-dsxys",@"name":@"大师兄影视",@"url":@"https://dsxys.com",@"symbol":@"play.rectangle.fill",@"color":@"FF3B30",@"inWidget":@NO},
        @{@"id":@"preset-daohang",@"name":@"我的导航站",@"url":@"https://repo.lidahai.dpdns.org/daohang.html",@"symbol":@"safari.fill",@"color":@"007AFF",@"inWidget":@NO},
        @{@"id":@"preset-yuan",@"name":@"我的越狱源",@"url":@"https://repo.lidahai.dpdns.org/",@"symbol":@"archivebox.fill",@"color":@"30B0C7",@"inWidget":@NO},
    ];
}
// v3.13 预设：用户照片定名单，只加这 10 条（名称/URL 照原样），
// 其余 iOS-URL-Scheme 仓库条目不加。默认未添加、绿色 + 添加；
// 已有存档补一次、删掉不重冒（pin_presets_v313），按 URL 去重
// （淘宝 taobao:// 已有就不重复加）。
static NSArray *PinPresetsV313(void) {
    return @[
        @{@"id":@"preset-v313-files",@"name":@"文件",@"url":@"shareddocuments://aaaa",@"symbol":@"folder.fill",@"color":@"007AFF",@"inWidget":@NO},
        @{@"id":@"preset-v313-mail",@"name":@"邮箱",@"url":@"Message://",@"symbol":@"envelope.fill",@"color":@"0A84FF",@"inWidget":@NO},
        @{@"id":@"preset-v313-notes",@"name":@"备忘录",@"url":@"mobilenotes://",@"symbol":@"note.text",@"color":@"FFCC00",@"inWidget":@NO},
        @{@"id":@"preset-v313-taobao",@"name":@"淘宝",@"url":@"taobao://",@"symbol":@"bag.fill",@"color":@"FF5000",@"inWidget":@NO},
        @{@"id":@"preset-v313-jd",@"name":@"京东",@"url":@"openApp.jdMobile://",@"symbol":@"cart.fill",@"color":@"E1251B",@"inWidget":@NO},
        @{@"id":@"preset-v313-qianji",@"name":@"记账",@"url":@"qianji://",@"symbol":@"creditcard.fill",@"color":@"34C759",@"inWidget":@NO},
        @{@"id":@"preset-v313-sg",@"name":@"sg",@"url":@"sg://",@"symbol":@"paperplane.fill",@"color":@"229ED9",@"inWidget":@NO},
        @{@"id":@"preset-v313-shortcuts",@"name":@"快捷指令",@"url":@"shortcuts://",@"symbol":@"rectangle.stack.fill",@"color":@"5856D6",@"inWidget":@NO},
        @{@"id":@"preset-v313-alook",@"name":@"alook",@"url":@"Alook://",@"symbol":@"safari.fill",@"color":@"FF9500",@"inWidget":@NO},
        @{@"id":@"preset-v313-douyin",@"name":@"抖音",@"url":@"awemesso://",@"symbol":@"music.note",@"color":@"161823",@"inWidget":@NO},
    ];
}
static NSUserDefaults *GroupDefaults(void) {
    if (![[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:kGroup]) return nil;
    return [[NSUserDefaults alloc] initWithSuiteName:kGroup];
}
static BOOL GroupAvailable(void) { return GroupDefaults() != nil; }
static NSString *const kKeyV2 = @"pin_actions_v2";
// v3.5 定责：v3.4 删空后小组件仍显示默认 8 个，说明共享存档根本没到
// 小组件——签名重签把 App Group 权限去掉（v2.3 已实证容器打不开）时，
// 主 App 写 standard、小组件读自己的 standard，永远是默认；另外
// placeholder 旧版返回默认、主 App 启动不重刷，旧快照也会冒默认。
// 修法三路并行：①存档升级带时间戳的信封，group defaults/group 容器
// 文件/standard 三处都写，读取认最新一份（旧 v1 数组时间戳按 0）；
// ②主 App 本机开 127.0.0.1 同步口，小组件/Today 刷新时直连取最新
// 存档并缓存进自己沙盒，不依赖 App Group 权限；③小组件无存档显示
// 添加提示、永不回默认，placeholder 也不再给默认。
static NSData *gEnvelopeData = nil;
// v3.14 同步定责：旧版每次打开/回前台/保存都 reloadAllTimelines，
// 系统刷新预算被无谓刷新耗尽后，真正新增/添加时 reload 被系统忽略，
// 小组件只能等 30 分钟 timeline 兜底；且 timeline 真跑时主 App 多半
// 已被挂起、127.0.0.1 同步口连不上，只能读旧缓存（只剩一个淘宝）。
// 修法：内容没变不重写 ts 不 reload；变了才定向 reload 一种 kind；
// 退后台时若新存档还没被小组件取走，再 reload 一次并后台保活同步口。
static NSString *gLastReloadJSON = nil;   // 最近一次 reload 的动作 JSON
static NSString *gLastServedJSON = nil;   // 同步口最近一次发出的动作 JSON
static UIBackgroundTaskIdentifier gSyncBG = 0;
static NSString *CanonicalJSON(id obj) {
    NSData *d = [NSJSONSerialization dataWithJSONObject:obj
        options:NSJSONWritingSortedKeys error:nil];
    return d ? [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding] : nil;
}
static void PinReloadWidget(void) {
    Class reloader = NSClassFromString(@"PinWidgetReloader");
    if ([reloader respondsToSelector:@selector(reloadKind)])
        [reloader performSelector:@selector(reloadKind)];
    else if ([reloader respondsToSelector:@selector(reloadAll)])
        [reloader performSelector:@selector(reloadAll)];
}
static void PinKeepAliveForSync(void) {
    if (gSyncBG) { [[UIApplication sharedApplication] endBackgroundTask:gSyncBG]; gSyncBG = 0; }
    // 不自己掐 20 秒，让系统给满后台时间（约 30 秒），等小组件来取
    gSyncBG = [[UIApplication sharedApplication] beginBackgroundTaskWithName:@"PinSync" expirationHandler:^{
        [[UIApplication sharedApplication] endBackgroundTask:gSyncBG]; gSyncBG = 0;
    }];
}
static NSDictionary *ParseEnvelope(NSData *d) {
    if (!d) return nil;
    id o = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
    if ([o isKindOfClass:[NSDictionary class]] && [o[@"actions"] isKindOfClass:[NSArray class]])
        return @{@"ts": @([o[@"ts"] doubleValue]), @"actions": o[@"actions"]};
    if ([o isKindOfClass:[NSArray class]]) return @{@"ts": @0, @"actions": o}; // v1 旧存档
    return nil;
}
static NSURL *GroupFileURL(void) {
    NSURL *c = [[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:kGroup];
    return c ? [c URLByAppendingPathComponent:@"pin_actions_v2.json"] : nil;
}
// 本机同步口：只绑 127.0.0.1，外网进不来；回当前信封 JSON。
// v3.14：每连接一线程（旧版单线程 accept 循环，一个慢连接堵住后面
// 全部请求，小组件 timeline 超时只能读旧缓存），记录发出内容供
// 退后台判断新存档是否已被取走。
static void StartSyncServer(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        signal(SIGPIPE, SIG_IGN);
        [NSThread detachNewThreadWithBlock:^{
            int fd = socket(AF_INET, SOCK_STREAM, 0);
            if (fd < 0) return;
            int on = 1; setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &on, sizeof(on));
            struct sockaddr_in addr = {0};
            addr.sin_family = AF_INET; addr.sin_port = htons(18923);
            addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
            if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0 || listen(fd, 16) != 0) { close(fd); return; }
            for (;;) {
                int c = accept(fd, NULL, NULL);
                if (c < 0) continue;
                [NSThread detachNewThreadWithBlock:^{
                    struct timeval tv = {1, 0};
                    setsockopt(c, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
                    setsockopt(c, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));
                    char buf[2048]; (void)recv(c, buf, sizeof(buf), 0);
                    NSData *body = nil;
                    @synchronized ([NSUserDefaults class]) { body = gEnvelopeData; }
                    NSString *head = body
                        ? [NSString stringWithFormat:@"HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %lu\r\nConnection: close\r\n\r\n", (unsigned long)body.length]
                        : @"HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
                    NSData *hd = [head dataUsingEncoding:NSUTF8StringEncoding];
                    (void)send(c, hd.bytes, hd.length, 0);
                    if (body) {
                        (void)send(c, body.bytes, body.length, 0);
                        NSDictionary *e = ParseEnvelope(body);
                        if (e) @synchronized ([NSUserDefaults class]) {
                            gLastServedJSON = CanonicalJSON(e[@"actions"]);
                        }
                    }
                    close(c);
                }];
            }
        }];
    });
}
static NSMutableArray *LoadActions(void) {
    // 候选按可信度排：standard 是主 App 自己写的真值优先，时间戳相同不被旧 group 盖
    NSMutableArray *cands = [NSMutableArray array];
    NSUserDefaults *std = [NSUserDefaults standardUserDefaults];
    NSUserDefaults *g = GroupDefaults();
    for (NSData *d in @[[std dataForKey:kKeyV2] ?: [NSNull null],
                        [g dataForKey:kKeyV2] ?: [NSNull null],
                        GroupFileURL() ? ([NSData dataWithContentsOfURL:GroupFileURL()] ?: [NSNull null]) : [NSNull null],
                        [std dataForKey:kKey] ?: [NSNull null],
                        [g dataForKey:kKey] ?: [NSNull null]]) {
        if ([d isKindOfClass:[NSData class]]) {
            NSDictionary *e = ParseEnvelope(d);
            if (e) [cands addObject:e];
        }
    }
    NSDictionary *best = nil;
    for (NSDictionary *e in cands)
        if (!best || [e[@"ts"] doubleValue] > [best[@"ts"] doubleValue]) best = e;
    NSArray *raw = best ? best[@"actions"] : PinDefaults(); // 从没存过才给默认（主 App 首开播种）
    // v3.6 预设补一次：已有存档也补进列表（未添加态），删后不重冒
    if (![std boolForKey:@"pin_presets_v36"]) {
        NSMutableArray *merged = [raw mutableCopy];
        NSMutableSet *urls = [NSMutableSet set];
        for (NSDictionary *a in raw) if ([a isKindOfClass:[NSDictionary class]] && a[@"url"]) [urls addObject:a[@"url"]];
        for (NSDictionary *a in PinPresets()) if (![urls containsObject:a[@"url"]]) [merged addObject:a];
        raw = merged;
        [std setBool:YES forKey:@"pin_presets_v36"]; [std synchronize];
    }
    // v3.13 预设补一次：同 v3.6 机制，按 URL 去重、删后不重冒
    if (![std boolForKey:@"pin_presets_v313"]) {
        NSMutableArray *merged = [raw mutableCopy];
        NSMutableSet *urls = [NSMutableSet set];
        for (NSDictionary *a in raw) if ([a isKindOfClass:[NSDictionary class]] && a[@"url"]) [urls addObject:a[@"url"]];
        for (NSDictionary *a in PinPresetsV313()) if (![urls containsObject:a[@"url"]]) [merged addObject:a];
        raw = merged;
        [std setBool:YES forKey:@"pin_presets_v313"]; [std synchronize];
    }
    NSMutableArray *sel = [NSMutableArray array], *unsel = [NSMutableArray array];
    NSMutableSet *seenIDs = [NSMutableSet set];
    for (NSDictionary *a in raw) {
        if (![a isKindOfClass:[NSDictionary class]]) continue;
        NSMutableDictionary *m = [a mutableCopy];
        // v3.14：id 缺失/重复当场修复——重复 id 让小组件 SwiftUI
        // ForEach 复用错位（淘宝格子显示微信图标）
        if (![m[@"id"] isKindOfClass:[NSString class]] || ![m[@"id"] length] ||
            [seenIDs containsObject:m[@"id"]])
            m[@"id"] = [NSUUID UUID].UUIDString;
        [seenIDs addObject:m[@"id"]];
        if (!m[@"inWidget"]) m[@"inWidget"] = @YES;
        [m[@"inWidget"] boolValue] ? [sel addObject:m] : [unsel addObject:m];
    }
    [sel addObjectsFromArray:unsel];
    return sel;
}
static void SaveActions(NSArray *list) {
    // id 唯一化（编辑/新增路径也走这里，一处兜底）
    NSMutableSet *seenIDs = [NSMutableSet set];
    for (id a in list) {
        if (![a isKindOfClass:[NSMutableDictionary class]]) continue;
        if (![a[@"id"] isKindOfClass:[NSString class]] || ![a[@"id"] length] ||
            [seenIDs containsObject:a[@"id"]])
            a[@"id"] = [NSUUID UUID].UUIDString;
        [seenIDs addObject:a[@"id"]];
    }
    NSString *json = CanonicalJSON(list);
    NSUserDefaults *std = [NSUserDefaults standardUserDefaults];
    NSDictionary *stored = ParseEnvelope([std dataForKey:kKeyV2]);
    BOOL changed = !stored || ![CanonicalJSON(stored[@"actions"]) isEqualToString:json];
    // 内容没变：不 bump ts、不 reload（省系统刷新预算，v3.14 定责见上），
    // 只把三通道与同步口补齐到同一份信封
    double ts = changed ? [NSDate date].timeIntervalSince1970
                        : [stored[@"ts"] doubleValue];
    if (ts <= 0) ts = [NSDate date].timeIntervalSince1970;
    NSData *env = [NSJSONSerialization dataWithJSONObject:@{@"ts": @(ts), @"actions": list} options:0 error:nil];
    NSData *legacy = [NSJSONSerialization dataWithJSONObject:list options:0 error:nil];
    @synchronized ([NSUserDefaults class]) { gEnvelopeData = env; }
    NSUserDefaults *g = GroupDefaults();
    [g setObject:env forKey:kKeyV2]; [g setObject:legacy forKey:kKey]; [g synchronize];
    NSURL *f = GroupFileURL(); if (f) [env writeToURL:f atomically:YES];
    [std setObject:env forKey:kKeyV2]; [std setObject:legacy forKey:kKey]; [std synchronize];
    StartSyncServer();
    if (changed) {
        PinKeepAliveForSync();
        gLastReloadJSON = json;
        PinReloadWidget();
    }
}
// 回前台：开同步口；新存档还没被小组件取走才 reload（不白耗预算）。
// 同步口信封为空（冷启动转跳没建 UI）时从 standard 补上能发。
static void PinSyncForeground(void) {
    StartSyncServer();
    @synchronized ([NSUserDefaults class]) {
        if (!gEnvelopeData)
            gEnvelopeData = [[NSUserDefaults standardUserDefaults] dataForKey:kKeyV2];
    }
    if (gLastReloadJSON && ![gLastReloadJSON isEqualToString:gLastServedJSON]) {
        PinKeepAliveForSync();
        PinReloadWidget();
    }
}
// 退后台（用户添加完滑回桌面看小组件的时刻）：新存档没被取走就
// 再 reload 一次 + 后台保活同步口，让 timeline 这时能直连取到最新。
static void PinSyncBackground(void) {
    if (!gLastReloadJSON || [gLastReloadJSON isEqualToString:gLastServedJSON]) return;
    StartSyncServer();
    PinKeepAliveForSync();
    PinReloadWidget();
}
static UIColor *HexColor(NSString *hex) {
    unsigned v = 0;
    [[NSScanner scannerWithString:hex ?: @"007AFF"] scanHexInt:&v];
    return [UIColor colorWithRed:((v>>16)&0xff)/255.0 green:((v>>8)&0xff)/255.0 blue:(v&0xff)/255.0 alpha:1];
}


// 列表小图标（照启动器样式）：36pt 圆角方块，自定义图裁进圆角，
// SF Symbol 白字压彩色底。cell imageView 按图片尺寸排版，
// 直接塞 120px 原图会撑满整行（v1.7 真机图），必须先缩到 36。
static UIImage *PinIconImage(NSDictionary *a, CGFloat size) {
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(size,size), NO, 0);
    CGRect r = CGRectMake(0,0,size,size);
    [[UIBezierPath bezierPathWithRoundedRect:r cornerRadius:size*0.28] addClip];
    if (a[@"icon"]) {
        UIImage *img = [UIImage imageWithData:[[NSData alloc] initWithBase64EncodedString:a[@"icon"] options:0]];
        if (img) { [img drawInRect:r]; }
        else { [HexColor(a[@"color"]) setFill]; UIRectFill(r); }
    } else {
        [HexColor(a[@"color"]) setFill]; UIRectFill(r);
        UIImage *sym = [UIImage systemImageNamed:a[@"symbol"] ?: @"app.fill"
            withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size*0.45 weight:UIImageSymbolWeightSemibold]];
        sym = [sym imageWithTintColor:UIColor.whiteColor renderingMode:UIImageRenderingModeAlwaysOriginal];
        CGSize ss = sym.size;
        [sym drawInRect:CGRectMake((size-ss.width)/2,(size-ss.height)/2,ss.width,ss.height)];
    }
    UIImage *out = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [out imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

@interface EditVC : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, strong) NSMutableDictionary *action;
@property (nonatomic, strong) NSArray *fields;
@property (nonatomic, strong) UIImageView *preview;
@property (nonatomic, copy) void (^onSave)(NSDictionary *);
@end
@implementation EditVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = CNCNCanvas();
    self.title = self.action[@"name"] ? @"编辑动作" : @"添加动作";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"保存" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
    self.navigationItem.rightBarButtonItem.tintColor = CNCNAccent();
    NSArray *labels = @[@"名称（小组件图标下显示的名字）",@"URL（点按跳转地址，如 weixin://）",@"图标（SF Symbol 名，选了自定义图片则优先用图片）",@"颜色（图标底色，十六进制，如 07C160）"];
    NSArray *keys = @[@"name",@"url",@"symbol",@"color"];
    NSMutableArray *fs = [NSMutableArray array];
    CGFloat y = 110;
    for (NSUInteger i = 0; i < labels.count; i++) {
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20,y,self.view.bounds.size.width-40,20)];
        l.text = labels[i]; l.font = CNFontEyebrow(); l.textColor = CNCNSecondary();
        [self.view addSubview:l];
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(20,y+22,self.view.bounds.size.width-40,40)];
        tf.text = self.action[keys[i]]; tf.backgroundColor = CNCNSurface(); tf.layer.cornerRadius = CNRadiusTile; tf.layer.cornerCurve = kCACornerCurveContinuous; tf.font = CNFontBody(); tf.textColor = CNCNText();
        tf.leftView = [[UIView alloc] initWithFrame:CGRectMake(0,0,10,1)]; tf.leftViewMode = UITextFieldViewModeAlways;
        tf.autocapitalizationType = UITextAutocapitalizationTypeNone; tf.autocorrectionType = UITextAutocorrectionTypeNo;
        [self.view addSubview:tf]; [fs addObject:tf];
        y += 74;
    }
    self.fields = fs;
    self.preview = [[UIImageView alloc] initWithFrame:CGRectMake(20,y+6,56,56)];
    self.preview.layer.cornerRadius = 16; self.preview.layer.cornerCurve = kCACornerCurveContinuous; self.preview.clipsToBounds = YES; self.preview.contentMode = UIViewContentModeScaleAspectFill;
    self.preview.backgroundColor = CNCNSurface();
    if (self.action[@"icon"]) self.preview.image = [UIImage imageWithData:[[NSData alloc] initWithBase64EncodedString:self.action[@"icon"] options:0]];
    [self.view addSubview:self.preview];
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(90,y+16,220,36);
    [b setTitle:@"从相册选自定义图标" forState:UIControlStateNormal];
    [b addTarget:self action:@selector(pick) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:b];
    UILabel *note = [[UILabel alloc] initWithFrame:CGRectMake(20,y+72,self.view.bounds.size.width-40,40)];
    note.numberOfLines = 0; note.font = CNFontMeta(); note.textColor = CNCNSecondary();
    note.text = @"自定义图标经 App Group 同步到小组件；App Group 未生效时小组件显示默认动作，自定义图标不会同步。";
    [self.view addSubview:note];
}
- (void)pick {
    UIImagePickerController *pc = [[UIImagePickerController alloc] init];
    pc.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
    pc.delegate = self;
    [self presentViewController:pc animated:YES completion:nil];
}
- (void)imagePickerController:(UIImagePickerController *)pc didFinishPickingMediaWithInfo:(NSDictionary *)info {
    UIImage *img = info[UIImagePickerControllerOriginalImage];
    [pc dismissViewControllerAnimated:YES completion:nil];
    if (!img) return;
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(120,120), NO, 1);
    [img drawInRect:CGRectMake(0,0,120,120)];
    UIImage *small = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    self.preview.image = small;
    self.action[@"icon"] = [UIImageJPEGRepresentation(small, 0.85) base64EncodedStringWithOptions:0];
}
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)pc { [pc dismissViewControllerAnimated:YES completion:nil]; }
- (void)save {
    NSArray *keys = @[@"name",@"url",@"symbol",@"color"];
    for (NSUInteger i = 0; i < keys.count; i++) self.action[keys[i]] = [self.fields[i] text] ?: @"";
    if (![self.action[@"name"] length] || ![self.action[@"url"] length]) return;
    if (self.onSave) self.onSave(self.action);
    [self.navigationController popViewControllerAnimated:YES];
}
@end


// 行卡 cell：卡片 frame 在 layoutSubviews 里按最终 bounds 算。
// v2.0 在 cellForRow 里用未定宽的 bounds 算 backgroundView frame + FlexibleWidth，
// 真机白卡只剩右侧（用户图）。这里 layout 时重算，内容整体内缩 16。
@interface PinCell : UITableViewCell
@property (nonatomic, strong) UIView *card;
@end
@implementation PinCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)rid {
    if ((self = [super initWithStyle:style reuseIdentifier:rid])) {
        self.backgroundColor = UIColor.clearColor;
        self.contentView.backgroundColor = UIColor.clearColor;
        self.card = [[UIView alloc] init];
        self.card.backgroundColor = UIColor.clearColor; // v2.3 简约：普通列表行，无卡片无阴影
        self.backgroundView = [[UIView alloc] init];
        [self.backgroundView addSubview:self.card];
        self.selectedBackgroundView = [[UIView alloc] init];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.card.frame = self.bounds;
    self.contentView.frame = self.bounds;
    if (self.accessoryView) {
        CGRect af = self.accessoryView.frame;
        af.origin.x = self.bounds.size.width - af.size.width - 12;
        af.origin.y = (self.bounds.size.height - af.size.height) / 2;
        self.accessoryView.frame = af;
    }
}
@end

@interface ListVC : UITableViewController
@property (nonatomic, strong) NSMutableArray *actions;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIView *dock;
@end
@implementation ListVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"快捷跳转";
    self.actions = LoadActions();
    SaveActions(self.actions); // v3.5 首开播种/旧存档迁移三通道 + 刷小组件
    self.tableView.rowHeight = 60;
    self.tableView.backgroundColor = CNCNCanvas();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
    self.tableView.separatorInset = UIEdgeInsetsMake(0,72,0,0);
    self.tableView.contentInset = UIEdgeInsetsMake(0,0,24,0);
    UINavigationBarAppearance *nav = [[UINavigationBarAppearance alloc] init];
    [nav configureWithDefaultBackground];
    nav.titleTextAttributes = @{NSFontAttributeName: CNFontCardTitle(), NSForegroundColorAttributeName: CNCNInk()};
    self.navigationController.navigationBar.standardAppearance = nav;
    self.navigationController.navigationBar.scrollEdgeAppearance = nav;
    self.navigationController.navigationBar.tintColor = CNCNInk();
    [self buildHeader];
    [self buildDock];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(add)];
    self.navigationItem.leftBarButtonItem = self.editButtonItem; // 拖动排序=小组件顺序
}

// 头部只剩状态行（v2.8 按用户令删预览区，不恢复）。
// v3.2 恢复 URL 小组件：下方列表绿色 + 添加到小组件、绿色 ✓ 点按
// 移除（v2.6 添加路），只有添加的才在小组件展示。
- (void)buildHeader {
    CGFloat w = UIScreen.mainScreen.bounds.size.width;
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0,0,0,66)];
    hdr.backgroundColor = CNCNCanvas();
    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(16,8,w-32,52)];
    self.statusLabel.numberOfLines = 3;
    self.statusLabel.font = [UIFont systemFontOfSize:12];
    self.statusLabel.textColor = CNCNSecondary();
    self.statusLabel.text = @"负一屏编辑添加「快捷跳转」直跳不回 App（iOS 17 以下）；桌面小组件点按转跳。下方绿色 + 添加、绿色 ✓ 移除";
    [hdr addSubview:self.statusLabel];
    self.tableView.tableHeaderView = hdr;
    [self refreshWidgetStatus];
}
- (void)buildDock {
    // v2.3 简约版去掉悬浮 dock，保留空实现兼容各处调用
    [self.dock removeFromSuperview];
    self.dock = nil;
}
// 查桌面小组件种类，状态行明示：v3.2 只剩 URL 小组件 kind PinWidget；
// 还留着直跳旧位（PinWidgetDirectV31/PinWidgetDirect）已失效，提示删掉重加
- (void)refreshWidgetStatus {
    Class reloader = NSClassFromString(@"PinWidgetReloader");
    if (![reloader respondsToSelector:@selector(currentKinds:)]) return;
    __weak typeof(self) ws = self;
    void (^cb)(NSArray *) = ^(NSArray *kinds) {
        BOOL url = [kinds containsObject:@"PinWidget"];
        BOOL direct = [kinds containsObject:@"PinWidgetDirectV31"] || [kinds containsObject:@"PinWidgetDirect"];
        NSString *t;
        if (url && direct) t = @"✓ 「快捷跳转」已添加；直跳旧位已失效，长按删掉它";
        else if (url) t = @"✓ 小组件已添加，下方绿色 + 添加动作、绿色 ✓ 移除，左上「编辑」拖动排序";
        else if (direct) t = @"直跳旧位已失效：长按删掉，重新添加「快捷跳转」";
        else t = @"还没添加：负一屏底部「编辑」添加「快捷跳转」直跳（iOS 17 以下），或长按桌面添加小组件";
        ws.statusLabel.text = [t stringByAppendingString:GroupAvailable() ? @"\n同步：App Group 已生效" : @"\n同步：App Group 未生效（签名去权限），已走本机直连，打开本 App 时小组件更新"];
        ws.statusLabel.textColor = CNCNSecondary();
    };
    // 签后自检：appex 被签名工具丢弃时当场明示
    NSString *appex = [[NSBundle mainBundle].bundlePath stringByAppendingPathComponent:@"PlugIns/PinWidgetExtension.appex"];
    NSString *todayAppex = [[NSBundle mainBundle].bundlePath stringByAppendingPathComponent:@"PlugIns/PinTodayExtension.appex"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:appex] ||
        ![[NSFileManager defaultManager] fileExistsAtPath:todayAppex]) {
        self.statusLabel.text = @"小组件扩展被签名弄丢了：换签名工具重签，保留 PlugIns 里的扩展";
        self.statusLabel.textColor = CNCNSecondary();
        return;
    }
    [reloader performSelector:@selector(currentKinds:) withObject:cb];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshWidgetStatus];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return s == 0 ? (NSInteger)self.actions.count : 2;
}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    return s == 0 ? @"全部动作（绿色 + 添加到小组件，绿色 ✓ 点按移除）" : nil;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    if (s != 1) return nil;
    return @"v3.14：修小组件不同步——内容变了才定向刷新（旧版无谓刷新耗尽系统预算，新增/添加后小组件不跟）、退后台再刷一次并保活同步口、小组件直连取最新改短超时、图标不再串位；新增「已安装」入口试读已装 App 一键添加。版本 3.14";
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    PinCell *c = [t dequeueReusableCellWithIdentifier:@"c"] ?: [[PinCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    c.textLabel.font = [UIFont systemFontOfSize:17]; c.textLabel.textColor = CNCNInk();
    c.detailTextLabel.font = [UIFont systemFontOfSize:12]; c.detailTextLabel.textColor = CNCNSecondary();
    c.indentationWidth = 12; c.indentationLevel = 1;
    if (ip.section == 1) {
        if (ip.row == 0) {
            c.textLabel.text = @"添加动作"; c.detailTextLabel.text = nil; c.imageView.image = [UIImage systemImageNamed:@"plus.circle.fill"];
        } else {
            c.textLabel.text = @"已安装"; c.detailTextLabel.text = @"读已装 App，点按一键添加"; c.imageView.image = [UIImage systemImageNamed:@"square.grid.2x2.fill"];
        }
        c.accessoryView = nil; c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return c;
    }
    NSDictionary *a = self.actions[ip.row];
    c.textLabel.text = a[@"name"];
    c.detailTextLabel.text = a[@"url"];
    c.imageView.image = PinIconImage(a, 40);
    // 右侧绿色 +/✓ 添加移除（v2.6 路）+ ⓘ 编辑
    UIView *acc = [[UIView alloc] initWithFrame:CGRectMake(0,0,72,36)];
    BOOL inW = [a[@"inWidget"] boolValue];
    UIButton *togB = [UIButton buttonWithType:UIButtonTypeSystem];
    togB.frame = CGRectMake(0,3,36,30);
    [togB setImage:[UIImage systemImageNamed:inW ? @"checkmark.circle.fill" : @"plus.circle.fill"] forState:UIControlStateNormal];
    togB.tintColor = [UIColor systemGreenColor];
    togB.tag = ip.row;
    [togB addTarget:self action:@selector(toggleTap:) forControlEvents:UIControlEventTouchUpInside];
    [acc addSubview:togB];
    UIButton *infoB = [UIButton buttonWithType:UIButtonTypeSystem];
    infoB.frame = CGRectMake(36,3,36,30);
    [infoB setImage:[UIImage systemImageNamed:@"info.circle"] forState:UIControlStateNormal];
    infoB.tintColor = CNCNSecondary();
    infoB.tag = ip.row;
    [infoB addTarget:self action:@selector(infoTap:) forControlEvents:UIControlEventTouchUpInside];
    [acc addSubview:infoB];
    c.accessoryView = acc;
    c.accessoryType = UITableViewCellAccessoryNone;
    return c;
}
- (void)infoTap:(UIButton *)b { [self editIndex:b.tag]; }
- (void)toggleTap:(UIButton *)b {
    NSMutableDictionary *a = self.actions[b.tag];
    a[@"inWidget"] = @(![a[@"inWidget"] boolValue]);
    SaveActions(self.actions);
    [self.tableView reloadData];
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 1) { ip.row == 0 ? [self add] : [self showInstalled]; return; }
    NSURL *u = [NSURL URLWithString:self.actions[ip.row][@"url"]];
    if (u) [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:^(BOOL ok) {
        if (!ok) {
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"打不开" message:@"这个 URL 没有对应的 App，或 scheme 写错了" preferredStyle:UIAlertControllerStyleAlert];
            [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:ac animated:YES completion:nil];
        }
    }];
}
- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 0; }
- (BOOL)tableView:(UITableView *)t canMoveRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 0; }
- (void)tableView:(UITableView *)t moveRowAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    if (from.section != 0 || to.section != 0) return;
    id a = self.actions[from.row];
    [self.actions removeObjectAtIndex:from.row];
    [self.actions insertObject:a atIndex:to.row];
    SaveActions(self.actions);
}
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)s forRowAtIndexPath:(NSIndexPath *)ip {
    if (s == UITableViewCellEditingStyleDelete) {
        [self.actions removeObjectAtIndex:ip.row]; SaveActions(self.actions);
        [t deleteRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationAutomatic];
        [self buildHeader]; [self buildDock];
    }
}
- (void)add { [self editIndex:-1]; }
- (void)showInstalled {
    Class cls = NSClassFromString(@"InstalledVC");
    UIViewController *vc = [[cls alloc] initWithStyle:UITableViewStylePlain];
    __weak typeof(self) ws = self;
    void (^cb)(NSDictionary *) = ^(NSDictionary *a) {
        for (NSDictionary *e in ws.actions)
            if ([e[@"url"] isEqualToString:a[@"url"]]) return; // 已有不重复加
        NSMutableDictionary *m = [a mutableCopy];
        if (!m[@"id"]) m[@"id"] = [NSUUID UUID].UUIDString;
        [ws.actions addObject:m];
        SaveActions(ws.actions);
        [ws.tableView reloadData];
    };
    [vc setValue:cb forKey:@"onPick"];
    [self.navigationController pushViewController:vc animated:YES];
}
- (void)editIndex:(NSInteger)idx {
    EditVC *vc = [[EditVC alloc] init];
    vc.action = idx >= 0 ? [self.actions[idx] mutableCopy] : [@{@"name":@"",@"url":@"",@"symbol":@"app.fill",@"color":@"007AFF",@"inWidget":@YES} mutableCopy];
    __weak typeof(self) ws = self;
    vc.onSave = ^(NSDictionary *a) {
        NSMutableDictionary *m = [a mutableCopy];
        if (!m[@"id"]) m[@"id"] = [NSUUID UUID].UUIDString;
        if (idx >= 0) ws.actions[idx] = m;
        else [ws.actions addObject:m];
        SaveActions(ws.actions);
        [ws buildHeader]; [ws buildDock]; [ws.tableView reloadData];
    };
    [self.navigationController pushViewController:vc animated:YES];
}
@end


// v3.14 已安装列表（用户令试私有接口）：纯运行时反射
// LSApplicationWorkspace，不把私有符号写进链接表；沙盒拦/返回空
// 就明示读不到，不闪退。点按一键加成动作：scheme 能取到就取，
// 取不到存 bundleId 占位并在副标题/弹窗说明需改 URL。
@interface InstalledVC : UITableViewController
@property (nonatomic, strong) NSArray *apps; // @{name,bundleId,url}
@property (nonatomic, copy) void (^onPick)(NSDictionary *);
@end
@implementation InstalledVC
- (id)safe:(id)obj key:(NSString *)key {
    if (!obj || !key) return nil;
    @try {
        SEL sel = NSSelectorFromString(key);
        if ([obj respondsToSelector:sel]) return [obj performSelector:sel];
        return [obj valueForKey:key];
    } @catch (__unused NSException *e) { return nil; }
}
- (NSString *)schemeOf:(id)proxy {
    // 依次试：urlSchemes 数组 / infoDictionary 的 CFBundleURLTypes
    id schemes = [self safe:proxy key:@"urlSchemes"];
    if ([schemes isKindOfClass:[NSArray class]] && [schemes count] &&
        [schemes[0] isKindOfClass:[NSString class]] && [schemes[0] length])
        return schemes[0];
    id info = [self safe:proxy key:@"infoDictionary"];
    if ([info isKindOfClass:[NSDictionary class]]) {
        for (id t in info[@"CFBundleURLTypes"] ?: @[]) {
            if (![t isKindOfClass:[NSDictionary class]]) continue;
            for (id sc in t[@"CFBundleURLSchemes"] ?: @[])
                if ([sc isKindOfClass:[NSString class]] && [sc length]) return sc;
        }
    }
    return nil;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"已安装";
    self.tableView.backgroundColor = CNCNCanvas();
    NSMutableArray *out = [NSMutableArray array];
    @try {
        Class wsCls = NSClassFromString(@"LSApplicationWorkspace");
        id ws = wsCls ? [self safe:wsCls key:@"defaultWorkspace"] : nil;
        id all = [self safe:ws key:@"allApplications"];
        if (![all isKindOfClass:[NSArray class]] || ![all count])
            all = [self safe:ws key:@"allInstalledApplications"];
        NSString *own = [NSBundle mainBundle].bundleIdentifier;
        if ([all isKindOfClass:[NSArray class]]) {
            for (id proxy in all) {
                NSString *bid = [self safe:proxy key:@"bundleIdentifier"];
                if (![bid isKindOfClass:[NSString class]] || ![bid length]) continue;
                if ([bid isEqualToString:own]) continue;
                NSString *name = [self safe:proxy key:@"localizedName"];
                if (![name isKindOfClass:[NSString class]] || ![name length]) name = bid;
                NSString *scheme = [self schemeOf:proxy];
                [out addObject:@{@"name": name, @"bundleId": bid,
                                 @"url": scheme ? [scheme stringByAppendingString:@"://"] : bid,
                                 @"hasScheme": @(scheme != nil)}];
            }
        }
    } @catch (__unused NSException *e) { [out removeAllObjects]; }
    [out sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        return [a[@"name"] localizedCompare:b[@"name"]];
    }];
    self.apps = out;
    if (!out.count) {
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(24, 0, self.view.bounds.size.width - 48, 120)];
        l.numberOfLines = 0; l.textAlignment = NSTextAlignmentCenter;
        l.font = [UIFont systemFontOfSize:14]; l.textColor = CNCNSecondary();
        l.text = @"读不到已装 App\n（系统沙盒拦了私有接口，普通签名读不到；越狱/特殊签名才可能读到）";
        self.tableView.tableHeaderView = l;
    }
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s { return (NSInteger)self.apps.count; }
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"app"] ?:
        [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"app"];
    NSDictionary *a = self.apps[ip.row];
    c.textLabel.text = a[@"name"]; c.textLabel.textColor = CNCNInk();
    c.detailTextLabel.text = [a[@"hasScheme"] boolValue] ? a[@"url"]
        : [NSString stringWithFormat:@"%@（没取到 scheme，添加后需改 URL）", a[@"bundleId"]];
    c.detailTextLabel.textColor = CNCNSecondary();
    c.imageView.image = [UIImage systemImageNamed:@"app.fill"];
    c.accessoryType = UITableViewCellAccessoryNone;
    return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *a = self.apps[ip.row];
    if (self.onPick) self.onPick(@{@"name": a[@"name"], @"url": a[@"url"],
        @"symbol": @"app.fill", @"color": @"8E8E93", @"inWidget": @YES});
    NSString *msg = [a[@"hasScheme"] boolValue]
        ? [NSString stringWithFormat:@"「%@」已添加到动作列表并进小组件", a[@"name"]]
        : [NSString stringWithFormat:@"「%@」已添加，但没取到 scheme，URL 先用 bundleId 占位，去列表点 ⓘ 改成它的 URL 才能跳", a[@"name"]];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"已添加" message:msg preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}
@end

// v3.13 转跳无感化：上一版冷启动转跳先 buildUI 建整个列表
// （ListVC viewDidLoad 读存档+保存+开同步口+刷小组件）再 makeKeyAndVisible，
// 界面必然露一帧且拖慢 openURL；热启动也露列表，sceneDidBecomeActive
// 还先 PinSyncForeground 刷小组件才补跳。这版：拿到目标立刻 openURL，
// 不建 UI、不亮窗口、不读存档/不刷小组件，全部推迟到确认不是转跳
// （手动打开/转跳回来/打不开）才 buildUI。热启动 UI 已建时先同步盖
// 一层同色底再跳，列表不露。底色跟随深浅色（浅白/深黑，与
// UILaunchScreen 的 LaunchColor 双值一致）：纯透明做不到——系统启动
// 快照不透明，v1.4 透明窗实证被渲染成黑闪、v1.5 浅色成白闪；
// 跟随深浅色是三者里最不显眼的，但仍可能有一瞬同色底，不承诺完全无感。
static UIColor *LaunchColor(void) { return CNCNCanvas(); }
@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) NSURL *pendingURL;
@property (nonatomic, strong) NSDate *pendingDate;
@property (nonatomic, assign) NSInteger openAttempts;
@property (nonatomic, strong) UIView *coverView;
@property (nonatomic, assign) BOOL uiBuilt;
@property (nonatomic, copy) NSString *lastJumpKey;
@property (nonatomic, strong) NSDate *lastJumpDate;
- (void)handleJumpURL:(NSURL *)url;
- (void)handleDidBecomeActive;
- (void)buildUI;
- (void)showCover;
- (void)hideCover;
@end
@implementation AppDelegate
// iOS 27 SDK 编译的 App 必须采用 UIScene 生命周期：v1.6 没采用，
// 启动即被 ___UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption trap（.ips 实证）。
// 窗口改由 SceneDelegate 建，这里只交配置。
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)o {
    return YES;
}
- (UISceneConfiguration *)application:(UIApplication *)app configurationForConnectingSceneSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    UISceneConfiguration *config = [[UISceneConfiguration alloc] initWithName:@"Default Configuration" sessionRole:session.role];
    config.delegateClass = NSClassFromString(@"SceneDelegate");
    return config;
}
// 只在确认不是转跳时调用：建列表 + 亮窗口。转跳路径永不走这里，
// 冷启动转跳连窗口都不 makeKeyAndVisible，系统只剩启动同色底一瞬。
- (void)buildUI {
    if (!self.window) return;
    if (!self.uiBuilt) {
        self.uiBuilt = YES;
        ListVC *vc = [[ListVC alloc] initWithStyle:UITableViewStylePlain];
        self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:vc];
    }
    [self hideCover];
    [self.window makeKeyAndVisible];
}
// 热启动转跳：UI 已建、窗口已亮，先同步盖同色底（无动画）再 openURL，
// 列表一帧不露；冷启动 UI 未建时什么都不盖（窗口本就没亮）。
- (void)showCover {
    if (!self.uiBuilt || !self.window.rootViewController.view || self.coverView) return;
    UIView *v = [[UIView alloc] initWithFrame:self.window.bounds];
    v.backgroundColor = LaunchColor();
    v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.window addSubview:v];
    self.coverView = v;
}
- (void)hideCover {
    [self.coverView removeFromSuperview];
    self.coverView = nil;
}
// 小组件点按：系统把 pinwidget://open?u=<目标> 交给主 App，这里解出目标立即转跳（无延迟）。
- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary *)options {
    [self handleJumpURL:url];
    return YES;
}
- (void)handleJumpURL:(NSURL *)url {
    // scene 与 app 两条 openURL 通道可能重复送达同一 URL，1 秒内去重防重复转跳
    if ([self.lastJumpKey isEqualToString:url.absoluteString] &&
        [self.lastJumpDate timeIntervalSinceNow] > -1) return;
    self.lastJumpKey = url.absoluteString;
    self.lastJumpDate = [NSDate date];
    NSURL *target = nil;
    if ([url.scheme isEqualToString:@"pinwidget"]) {
        for (NSURLQueryItem *q in [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO].queryItems) {
            if ([q.name isEqualToString:@"u"] && q.value.length) target = [NSURL URLWithString:q.value];
        }
    } else if (url.scheme.length) {
        target = url;
    }
    if (!target) { [self buildUI]; return; }
    self.pendingURL = target;
    self.pendingDate = [NSDate date];
    self.openAttempts = 0;
    [self showCover]; // 热启动盖底；冷启动无 UI 可盖、窗口未亮
    // 不等 active、不建 UI 立刻发起转跳；太早被系统拒了，
    // didBecomeActive 时再补一次（那时也不先刷小组件/读存档）
    [self openPending];
}
- (void)handleDidBecomeActive {
    // pending 超过 3 秒说明是上次转跳的残留（手动打开 App），丢掉不乱跳
    if (self.pendingURL && [self.pendingDate timeIntervalSinceNow] < -3) {
        self.pendingURL = nil;
        [self buildUI];
        PinSyncForeground();
        return;
    }
    if (self.pendingURL) { [self openPending]; return; } // 转跳中：不建 UI、不刷小组件
    // 非转跳（手动打开/转跳成功后切回来）：这时才建界面+同步
    [self buildUI];
    PinSyncForeground();
}
- (void)openPending {
    NSURL *u = self.pendingURL;
    if (!u) return;
    self.openAttempts++;
    __weak typeof(self) ws = self;
    [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:^(BOOL ok) {
        if (ok) { ws.pendingURL = nil; return; }
        // 第一次失败多半是发起太早（还没 active）：前台时立刻补开一次；
        // 还在 inactive 就留 pending 等 didBecomeActive 补开；已退后台不乱跳
        UIApplicationState st = [UIApplication sharedApplication].applicationState;
        if (ws.openAttempts < 2 && st == UIApplicationStateActive) { [ws openPending]; return; }
        if (ws.openAttempts < 2 && st == UIApplicationStateInactive) return;
        ws.pendingURL = nil;
        // 打不开才建界面弹窗，不让用户对着空页；等根视图进层级再弹
        [ws buildUI];
        dispatch_async(dispatch_get_main_queue(), ^{
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"打不开" message:[NSString stringWithFormat:@"%@ 没有对应的 App，或 scheme 写错了", u.absoluteString] preferredStyle:UIAlertControllerStyleAlert];
            [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            [ws.window.rootViewController presentViewController:ac animated:YES completion:nil];
        });
    }];
}
@end
// UIScene 生命周期（iOS 27 SDK 强制，见 AppDelegate 注释）
@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end
@implementation SceneDelegate
- (AppDelegate *)appDelegate { return (AppDelegate *)[UIApplication sharedApplication].delegate; }
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    AppDelegate *ad = [self appDelegate];
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.backgroundColor = LaunchColor();
    // 最小空根视图：只给窗口一个同色底，不建列表、不读存档
    UIViewController *plain = [[UIViewController alloc] init];
    plain.view.backgroundColor = LaunchColor();
    self.window.rootViewController = plain;
    ad.window = self.window;
    NSURL *u = options.URLContexts.anyObject.URL;
    if (u) {
        // 冷启动转跳：不 buildUI、不 makeKeyAndVisible，拿到目标立刻跳；
        // 跳成/跳不成/切回来时由 handleDidBecomeActive/openPending 决定建界面
        [ad handleJumpURL:u];
    } else {
        [ad buildUI];
    }
}
// 小组件点按热启动：URL 经 scene 通道送达（冷启动走 willConnect 的 URLContexts）
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts {
    NSURL *u = contexts.anyObject.URL;
    if (u) [[self appDelegate] handleJumpURL:u];
}
// 退后台什么都不做：不建 UI、不盖遮罩（快照保持原样，手动切回不白屏）
- (void)sceneWillResignActive:(UIScene *)scene {}
// 真退后台才做同步收尾（添加完滑回桌面看小组件）：不碰界面/遮罩
- (void)sceneDidEnterBackground:(UIScene *)scene { PinSyncBackground(); }
// 同步刷小组件已挪进 handleDidBecomeActive 的非转跳分支，转跳时不抢跑
- (void)sceneDidBecomeActive:(UIScene *)scene { [[self appDelegate] handleDidBecomeActive]; }
@end
int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class])); }
}
