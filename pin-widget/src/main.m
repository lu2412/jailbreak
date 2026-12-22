#import <UIKit/UIKit.h>
#import <dlfcn.h>
#include <time.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <unistd.h>
#import <signal.h>
#import "DesignTokens.h" // Corner Nook 统一 Token（DESIGN.md）

static double PinNow(void){ struct timespec ts; clock_gettime(CLOCK_MONOTONIC,&ts); return ts.tv_sec+ts.tv_nsec/1e9; }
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
static NSString *gCurrentJSON = nil;      // 当前存档动作 JSON（v3.15：冷启动也填，不靠本进程 reload 记录）
static double gCurrentTS = 0;             // 当前存档 ts
static NSInteger gWidgetPlaced = -1;      // -1 未知 / 0 桌面没放 / 1 已放（状态行查 kinds 时填）
static NSDate *gLastReloadAt = nil;       // reload 节流，防回前台反复刷耗预算
static NSInteger gColumns = 5;            // v3.23 列数 3-6，默认五列，随信封同步
static NSInteger PinClampColumns(NSInteger c){ return c<3?3:(c>6?6:c); }
static UIBackgroundTaskIdentifier gSyncBG = 0;
// v3.15 定责（v3.14 真机仍只一个淘宝）：①用户旧版已全部添加，升级后
// 内容没变，v3.14「没变不 bump 不 reload」从未把存档推给小组件；
// ②gLastReloadJSON 是进程内变量，冷启动为 nil，回前台/退后台的
// 「没取走再 reload」两处都因 nil 直接返回，永远不补刷；
// ③小组件 fetchLocal 拿到主 App 最新存档后还要比 ts，旧缓存 ts
// 更大（旧版每次打开 bump）就把新存档丢掉、继续读旧缓存——直连
// 取到的本就是主 App 真值，不该再被 ts 否决（Shared.swift 同修）。
// 修法：新版首开强制 bump ts（保证大于旧存档）+定向 reload；
// 当前存档 JSON/ts 全局常驻，取走记录落盘（pin_last_served_*），
// 回前台/退后台按「已取走 ts < 当前 ts」判断补刷（节流 20 秒）；
// 状态行显示已添加数/存档时间/小组件取走数与时间，用户一眼能报。
static NSString *CanonicalJSON(id obj) {
    if (!obj || ![NSJSONSerialization isValidJSONObject:obj]) return nil;
    NSData *d = nil;
    @try { d = [NSJSONSerialization dataWithJSONObject:obj
        options:NSJSONWritingSortedKeys error:nil]; } @catch (NSException *e) { return nil; }
    return d ? [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding] : nil;
}
// v3.20 闪退定责：InstalledVC fetchIcon 回调时页面已退出，ws.actions
// 为 nil 还 SaveActions，dataWithJSONObject 抛异常 SIGABRT。保存前
// 一律清洗：只留字符串/数字/布尔，NSData 转 base64、NSURL 转字符串，
// 其余丢弃；list 为 nil 直接返回不存。
static NSMutableArray *PinSanitizeActions(NSArray *list) {
    if (![list isKindOfClass:[NSArray class]]) return nil;
    NSMutableArray *out = [NSMutableArray array];
    for (id a in list) {
        if (![a isKindOfClass:[NSDictionary class]]) continue;
        NSMutableDictionary *m = [NSMutableDictionary dictionary];
        for (id k in a) {
            if (![k isKindOfClass:[NSString class]]) continue;
            id v = a[k];
            if ([v isKindOfClass:[NSString class]] || [v isKindOfClass:[NSNumber class]])
                m[k] = v;
            else if ([v isKindOfClass:[NSData class]])
                m[k] = [(NSData *)v base64EncodedStringWithOptions:0];
            else if ([v isKindOfClass:[NSURL class]])
                m[k] = [(NSURL *)v absoluteString] ?: @"";
        }
        [out addObject:m];
    }
    return out;
}
// v3.17 瘦身：主 App 去 Swift。WidgetCenter 是 Swift-only 类，旧版靠
// 编入 WidgetReloader.swift 调用，代价是冷启动 dyld 要加载整套 Swift
// 运行时（libswiftCore/Foundation/Dispatch 等 20 个库）。这版改运行时
// 直调 WidgetKit 的 Swift ABI 符号：只在真要 reload 时 dlopen
// WidgetKit（转跳冷启动根本不碰），主二进制只链 UIKit/Foundation。
// 符号为公开 ABI（v3.16 二进制 undefined 表实证同名 thunk）：
// shared getter 无参返回单例；reloadTimelines(ofKind:) 的 self 走
// x20、String 两字走 x0/x1，"PinWidget" 是 9 字节 ASCII small string
// （w0=前8字节小端，w1=末字节|(0xE0|count)<<56）。任一符号缺失
// 静默放弃，靠 timeline 兜底，不闪退。
__attribute__((naked)) static void PinCallReloadKind(void *fn, void *self_, uint64_t w0, uint64_t w1) {
    __asm__ volatile(
        "stp x20, x30, [sp, #-16]!\n"
        "mov x9, x0\n"
        "mov x20, x1\n"
        "mov x0, x2\n"
        "mov x1, x3\n"
        "blr x9\n"
        "ldp x20, x30, [sp], #16\n"
        "ret\n");
}
__attribute__((naked)) static void PinCallReloadAll(void *fn, void *self_) {
    __asm__ volatile(
        "stp x20, x30, [sp, #-16]!\n"
        "mov x9, x0\n"
        "mov x20, x1\n"
        "blr x9\n"
        "ldp x20, x30, [sp], #16\n"
        "ret\n");
}
static void PinReloadWidget(void) {
    static void *center = NULL;
    static void *reloadKindFn = NULL;
    static void *reloadAllFn = NULL;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        void *h = dlopen("/System/Library/Frameworks/WidgetKit.framework/WidgetKit", RTLD_LAZY);
        if (!h) return;
        void *(*sharedFn)(void) = (void *(*)(void))dlsym(h, "$s9WidgetKit0A6CenterC6sharedACvgZ");
        if (!sharedFn) return;
        center = sharedFn(); // +1 故意不放，单例常驻
        reloadKindFn = dlsym(h, "$s9WidgetKit0A6CenterC15reloadTimelines6ofKindySS_tFTj");
        if (!reloadKindFn)
            reloadKindFn = dlsym(h, "$s9WidgetKit0A6CenterC15reloadTimelines6ofKindySS_tF");
        reloadAllFn = dlsym(h, "$s9WidgetKit0A6CenterC18reloadAllTimelinesyyFTj");
        if (!reloadAllFn)
            reloadAllFn = dlsym(h, "$s9WidgetKit0A6CenterC18reloadAllTimelinesyyF");
    });
    if (!center) return;
    // v3.32：直跳网格 kind "PinWidgetDirectGridV331" 共 23 字节，超 Swift
    // small string 15 字节上限没法内联传参；改走 reloadAllTimelines
    // 一次刷全部 kind。v3.35 URL 小组件已删、只剩直跳网格，刷新保留
    // 无害（主 App 改列表后顺带刷直跳网格），符号缺失才退回旧单 kind。
    if (reloadAllFn) {
        PinCallReloadAll(reloadAllFn, center);
    } else if (reloadKindFn) {
        uint64_t w0, w1;
        memcpy(&w0, "PinWidge", 8);
        w1 = (uint64_t)'t' | ((uint64_t)(0xE0 | 9) << 56);
        PinCallReloadKind(reloadKindFn, center, w0, w1);
    }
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
        return @{@"ts": @([o[@"ts"] doubleValue]), @"actions": o[@"actions"],
                 @"columns": @(PinClampColumns([o[@"columns"] integerValue] ? [o[@"columns"] integerValue] : 5))};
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
    // v3.15：不用 dispatch_once——旧版 bind 失败（端口被上个进程占等）
    // 就一辈子不再重试，同步口假死。失败清标记，下次调用再试。
    static BOOL started = NO;
    @synchronized ([NSUserDefaults class]) { if (started) return; started = YES; }
    signal(SIGPIPE, SIG_IGN);
    [NSThread detachNewThreadWithBlock:^{
            int fd = socket(AF_INET, SOCK_STREAM, 0);
            if (fd < 0) { @synchronized ([NSUserDefaults class]) { started = NO; } return; }
            int on = 1; setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &on, sizeof(on));
            struct sockaddr_in addr = {0};
            addr.sin_family = AF_INET; addr.sin_port = htons(18923);
            addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
            if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0 || listen(fd, 16) != 0) {
                close(fd);
                @synchronized ([NSUserDefaults class]) { started = NO; }
                return;
            }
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
                        if (e) {
                            NSInteger inW = 0;
                            for (NSDictionary *a in e[@"actions"])
                                if (![a isKindOfClass:[NSDictionary class]] || !a[@"inWidget"] || [a[@"inWidget"] boolValue]) inW++;
                            @synchronized ([NSUserDefaults class]) {
                                gLastServedJSON = CanonicalJSON(e[@"actions"]);
                            }
                            // 取走记录落盘：冷启动也知道小组件拿没拿到最新（状态行+补刷判断）
                            NSUserDefaults *std = [NSUserDefaults standardUserDefaults];
                            [std setDouble:[e[@"ts"] doubleValue] forKey:@"pin_last_served_ts"];
                            [std setInteger:inW forKey:@"pin_last_served_count"];
                            [std setDouble:[NSDate date].timeIntervalSince1970 forKey:@"pin_last_served_at"];
                            [std synchronize];
                        }
                    }
                    close(c);
                }];
            }
    }];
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
    // v3.23 列数：信封优先，旧信封无列数时读偏好，默认五列
    gColumns = PinClampColumns(best[@"columns"] ? [best[@"columns"] integerValue]
                              : ([std integerForKey:@"pin_columns"] ? [std integerForKey:@"pin_columns"] : 5));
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
static void SaveActionsForce(NSArray *rawList, BOOL force) {
    NSMutableArray *list = PinSanitizeActions(rawList);
    if (!list) return;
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
    gColumns = PinClampColumns(gColumns);
    BOOL changed = force || !stored || ![CanonicalJSON(stored[@"actions"]) isEqualToString:json]
        || [stored[@"columns"] integerValue] != gColumns;
    // 内容没变不 bump 不 reload（省预算）；force（新版首开）例外：
    // ts 强制大于旧存档并 reload，把存档推给还读旧缓存的小组件
    double now = [NSDate date].timeIntervalSince1970;
    double ts = changed ? MAX(now, [stored[@"ts"] doubleValue] + 1)
                        : [stored[@"ts"] doubleValue];
    if (ts <= 0) ts = now;
    gCurrentJSON = json; gCurrentTS = ts;
    NSData *env = [NSJSONSerialization dataWithJSONObject:@{@"ts": @(ts), @"actions": list, @"columns": @(gColumns)} options:0 error:nil];
    [std setInteger:gColumns forKey:@"pin_columns"];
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
        gLastReloadAt = [NSDate date];
        PinReloadWidget();
    }
}
static void SaveActions(NSArray *list) { SaveActionsForce(list, NO); }
// 当前存档还没被小组件取走？按落盘的取走 ts 比（冷启动也准）
static BOOL PinSyncPending(void) {
    if (gWidgetPlaced == 0) return NO; // 桌面没放小组件，刷了白耗预算
    double curTS = gCurrentTS;
    if (curTS <= 0) {
        NSDictionary *e = ParseEnvelope([[NSUserDefaults standardUserDefaults] dataForKey:kKeyV2]);
        if (!e) return NO;
        curTS = [e[@"ts"] doubleValue]; gCurrentTS = curTS;
        gCurrentJSON = CanonicalJSON(e[@"actions"]);
    }
    double served = [[NSUserDefaults standardUserDefaults] doubleForKey:@"pin_last_served_ts"];
    if (served >= curTS) return NO;
    if (gLastServedJSON && gCurrentJSON && [gLastServedJSON isEqualToString:gCurrentJSON]) return NO;
    return YES;
}
static void PinReloadIfPending(BOOL force) {
    if (!PinSyncPending()) return;
    if (!force && gLastReloadAt && [gLastReloadAt timeIntervalSinceNow] > -20) return; // 节流
    StartSyncServer();
    PinKeepAliveForSync();
    gLastReloadJSON = gCurrentJSON;
    gLastReloadAt = [NSDate date];
    PinReloadWidget();
}
// 回前台：开同步口；最新存档还没被小组件取走就补 reload（v3.15 按
// 落盘取走 ts 判断，冷启动也准；旧版靠进程内 gLastReloadJSON，
// 冷启动为 nil 永远不补刷）。同步口信封为空时从 standard 补上。
static void PinSyncForeground(void) {
    StartSyncServer();
    @synchronized ([NSUserDefaults class]) {
        if (!gEnvelopeData)
            gEnvelopeData = [[NSUserDefaults standardUserDefaults] dataForKey:kKeyV2];
    }
    PinReloadIfPending(NO);
}
// 退后台（添加完滑回桌面看小组件的时刻）：没取走就 reload+保活同步口
static void PinSyncBackground(void) { PinReloadIfPending(YES); }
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
@property (nonatomic, strong) UILabel *iconNote;
@property (nonatomic, copy) void (^onSave)(NSDictionary *);
@end
@implementation EditVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = CNCNCanvas();
    self.title = self.action[@"name"] ? @"编辑动作" : @"添加动作";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"保存" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
    self.navigationItem.rightBarButtonItem.tintColor = CNCNAccent();
    NSArray *labels = @[@"名称",@"URL",@"图标",@"颜色"];
    NSArray *keys = @[@"name",@"url",@"symbol",@"color"];
    NSMutableArray *fs = [NSMutableArray array];
    CGFloat y = 110;
    for (NSUInteger i = 0; i < labels.count; i++) {
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20,y,self.view.bounds.size.width-40,20)];
        l.text = labels[i]; l.font = CNFontEyebrow(); l.textColor = CNCNSecondary();
        [self.view addSubview:l];
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(20,y+22,self.view.bounds.size.width-40,40)];
        tf.text = self.action[keys[i]]; tf.placeholder = @[@"微信",@"weixin://",@"message.fill",@"07C160"][i]; tf.backgroundColor = CNCNSurface(); tf.layer.cornerRadius = CNRadiusTile; tf.layer.cornerCurve = @"continuous"; tf.font = CNFontBody(); tf.textColor = CNCNText();
        tf.leftView = [[UIView alloc] initWithFrame:CGRectMake(0,0,10,1)]; tf.leftViewMode = UITextFieldViewModeAlways;
        tf.autocapitalizationType = UITextAutocapitalizationTypeNone; tf.autocorrectionType = UITextAutocorrectionTypeNo;
        [self.view addSubview:tf]; [fs addObject:tf];
        y += 74;
    }
    self.fields = fs;
    self.preview = [[UIImageView alloc] initWithFrame:CGRectMake(20,y+6,56,56)];
    self.preview.layer.cornerRadius = 16; self.preview.layer.cornerCurve = @"continuous"; self.preview.clipsToBounds = YES; self.preview.contentMode = UIViewContentModeScaleAspectFill;
    self.preview.backgroundColor = CNCNSurface();
    if (self.action[@"icon"]) self.preview.image = [UIImage imageWithData:[[NSData alloc] initWithBase64EncodedString:self.action[@"icon"] options:0]];
    [self.view addSubview:self.preview];
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(90,y,240,32);
    b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [b setTitle:@"相册图标" forState:UIControlStateNormal];
    [b addTarget:self action:@selector(pick) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:b];
    // v3.15：从 App Store 按名称取图标（iTunes Search API）
    UIButton *ab = [UIButton buttonWithType:UIButtonTypeSystem];
    ab.frame = CGRectMake(90,y+32,240,32);
    ab.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [ab setTitle:@"App Store 图标" forState:UIControlStateNormal];
    [ab addTarget:self action:@selector(fetchAppStoreIcon) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:ab];
    UIButton *cb = [UIButton buttonWithType:UIButtonTypeSystem];
    cb.frame = CGRectMake(90,y+64,240,32);
    cb.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [cb setTitle:@"清除图标" forState:UIControlStateNormal];
    [cb addTarget:self action:@selector(clearIcon) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:cb];
    UILabel *note = [[UILabel alloc] initWithFrame:CGRectMake(20,y+100,self.view.bounds.size.width-40,20)];
    note.numberOfLines = 1; note.font = CNFontMeta(); note.textColor = CNCNSecondary();
    [self.view addSubview:note];
    self.iconNote = note;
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
- (void)clearIcon {
    [self.action removeObjectForKey:@"icon"];
    self.preview.image = nil;
    self.iconNote.text = @"已清除，保存生效";
}
- (void)iconAlert:(NSString *)msg {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"取图标失败" message:msg preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}
- (void)applyIconImage:(UIImage *)img name:(NSString *)name {
    if (!img) { [self iconAlert:@"下载失败"]; return; }
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(120,120), NO, 1);
    [img drawInRect:CGRectMake(0,0,120,120)];
    UIImage *small = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    self.preview.image = small;
    self.action[@"icon"] = [UIImageJPEGRepresentation(small, 0.85) base64EncodedStringWithOptions:0];
    self.iconNote.text = @"已取到，保存生效";
}
- (void)downloadIcon:(NSString *)urlStr name:(NSString *)name {
    NSURL *u = [NSURL URLWithString:urlStr ?: @""];
    if (!u) { [self iconAlert:@"无图标"]; return; }
    self.iconNote.text = @"下载中…";
    __weak typeof(self) ws = self;
    [[[NSURLSession sharedSession] dataTaskWithURL:u completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        UIImage *img = d ? [UIImage imageWithData:d] : nil;
        dispatch_async(dispatch_get_main_queue(), ^{ [ws applyIconImage:img name:name]; });
    }] resume];
}
// v3.15：按动作名称走 iTunes Search API 取 artworkUrl512；
// 多结果列前几个选，失败弹窗说明。网络全防御式，不闪退。
- (void)fetchAppStoreIcon {
    NSString *term = [[self.fields[0] text] stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!term.length) term = self.action[@"name"];
    if (!term.length) { [self iconAlert:@"先填名称"]; return; }
    NSURLComponents *c = [NSURLComponents componentsWithString:@"https://itunes.apple.com/search"];
    c.queryItems = @[[NSURLQueryItem queryItemWithName:@"term" value:term],
                     [NSURLQueryItem queryItemWithName:@"entity" value:@"software"],
                     [NSURLQueryItem queryItemWithName:@"country" value:@"CN"],
                     [NSURLQueryItem queryItemWithName:@"limit" value:@"10"]];
    self.iconNote.text = @"搜索中…";
    __weak typeof(self) ws = self;
    [[[NSURLSession sharedSession] dataTaskWithURL:c.URL completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        NSArray *results = nil;
        if (d) {
            id o = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
            if ([o isKindOfClass:[NSDictionary class]] && [o[@"results"] isKindOfClass:[NSArray class]])
                results = o[@"results"];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!results.count) {
                [ws iconAlert:e ? @"网络不通" : @"没搜到"];
                ws.iconNote.text = nil;
                return;
            }
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"选图标"
                message:nil
                preferredStyle:UIAlertControllerStyleActionSheet];
            NSUInteger n = MIN(results.count, (NSUInteger)6);
            for (NSUInteger i = 0; i < n; i++) {
                NSDictionary *it = results[i];
                if (![it isKindOfClass:[NSDictionary class]]) continue;
                NSString *name = [it[@"trackName"] isKindOfClass:[NSString class]] ? it[@"trackName"] : term;
                NSString *art = [it[@"artworkUrl512"] isKindOfClass:[NSString class]] ? it[@"artworkUrl512"]
                              : ([it[@"artworkUrl100"] isKindOfClass:[NSString class]] ? it[@"artworkUrl100"] : nil);
                [ac addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault
                    handler:^(__unused UIAlertAction *a) { [ws downloadIcon:art name:name]; }]];
            }
            [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
            ac.popoverPresentationController.sourceView = ws.view;
            ac.popoverPresentationController.sourceRect = CGRectMake(ws.view.bounds.size.width/2, ws.view.bounds.size.height/2, 1, 1);
            [ws presentViewController:ac animated:YES completion:nil];
        });
    }] resume];
}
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


// v3.19 已装检测：沙盒不给枚举本机 App，只能预置常用名单逐个
// canOpenURL 探（scheme 须同步写进 Info.plist LSApplicationQueriesSchemes，
// 系统上限 50 个，名单挑最常用且 scheme 可查证的）。只显示探到的，
// 点按一键加成动作进小组件并顺带 App Store 取图标；探不到明示，
// 不在名单里的 App 探不到（手动添加照旧）。
static NSArray *PinInstalledCatalog(void) {
    return @[
        @{@"name":@"微信",@"url":@"weixin://",@"symbol":@"message.fill",@"color":@"07C160"},
        @{@"name":@"支付宝",@"url":@"alipays://",@"symbol":@"yensign.circle.fill",@"color":@"1677FF"},
        @{@"name":@"淘宝",@"url":@"taobao://",@"symbol":@"bag.fill",@"color":@"FF5000"},
        @{@"name":@"京东",@"url":@"openApp.jdMobile://",@"symbol":@"cart.fill",@"color":@"E1251B"},
        @{@"name":@"抖音",@"url":@"snssdk1128://",@"symbol":@"music.note",@"color":@"161823"},
        @{@"name":@"小红书",@"url":@"xhsdiscover://",@"symbol":@"book.fill",@"color":@"FF2D55"},
        @{@"name":@"美团",@"url":@"imeituan://",@"symbol":@"fork.knife",@"color":@"FFC300"},
        @{@"name":@"饿了么",@"url":@"eleme://",@"symbol":@"bag.fill",@"color":@"0097FF"},
        @{@"name":@"拼多多",@"url":@"pinduoduo://",@"symbol":@"cart.fill",@"color":@"E02E24"},
        @{@"name":@"哔哩哔哩",@"url":@"bilibili://",@"symbol":@"play.rectangle.fill",@"color":@"FB7299"},
        @{@"name":@"微博",@"url":@"sinaweibo://",@"symbol":@"eye.fill",@"color":@"E6162D"},
        @{@"name":@"知乎",@"url":@"zhihu://",@"symbol":@"text.bubble.fill",@"color":@"0066FF"},
        @{@"name":@"高德地图",@"url":@"iosamap://",@"symbol":@"map.fill",@"color":@"0091FF"},
        @{@"name":@"百度地图",@"url":@"baidumap://",@"symbol":@"map.fill",@"color":@"3385FF"},
        @{@"name":@"网易云音乐",@"url":@"orpheus://",@"symbol":@"music.note",@"color":@"D33A31"},
        @{@"name":@"QQ音乐",@"url":@"qqmusic://",@"symbol":@"music.note",@"color":@"31C27C"},
        @{@"name":@"钉钉",@"url":@"dingtalk://",@"symbol":@"bell.fill",@"color":@"0089FF"},
        @{@"name":@"企业微信",@"url":@"wxwork://",@"symbol":@"briefcase.fill",@"color":@"2E6BE6"},
        @{@"name":@"飞书",@"url":@"feishu://",@"symbol":@"paperplane.fill",@"color":@"3370FF"},
        @{@"name":@"Telegram",@"url":@"tg://",@"symbol":@"paperplane.fill",@"color":@"229ED9"},
        @{@"name":@"WhatsApp",@"url":@"whatsapp://",@"symbol":@"phone.fill",@"color":@"25D366"},
        @{@"name":@"Instagram",@"url":@"instagram://",@"symbol":@"camera.fill",@"color":@"E1306C"},
        @{@"name":@"YouTube",@"url":@"youtube://",@"symbol":@"play.rectangle.fill",@"color":@"FF0000"},
        @{@"name":@"X",@"url":@"twitter://",@"symbol":@"at",@"color":@"161823"},
        @{@"name":@"QQ",@"url":@"mqq://",@"symbol":@"message.fill",@"color":@"12B7F5"},
        @{@"name":@"快手",@"url":@"kwai://",@"symbol":@"video.fill",@"color":@"FF4906"},
        @{@"name":@"闲鱼",@"url":@"fleamarket://",@"symbol":@"tag.fill",@"color":@"FFE60F"},
        @{@"name":@"大众点评",@"url":@"dianping://",@"symbol":@"star.fill",@"color":@"FF6633"},
        @{@"name":@"百度",@"url":@"baiduboxapp://",@"symbol":@"magnifyingglass",@"color":@"306EFF"},
        @{@"name":@"爱奇艺",@"url":@"iqiyi://",@"symbol":@"play.rectangle.fill",@"color":@"00BE06"},
        @{@"name":@"优酷",@"url":@"youku://",@"symbol":@"play.rectangle.fill",@"color":@"00A0E9"},
        @{@"name":@"腾讯视频",@"url":@"tenvideo2://",@"symbol":@"play.rectangle.fill",@"color":@"FF5C38"},
        @{@"name":@"携程",@"url":@"ctrip://",@"symbol":@"airplane",@"color":@"2577E3"},
        @{@"name":@"滴滴",@"url":@"diditaxi://",@"symbol":@"car.fill",@"color":@"FF7D41"},
        @{@"name":@"WPS",@"url":@"wpsoffice://",@"symbol":@"doc.fill",@"color":@"E60012"},
        @{@"name":@"腾讯会议",@"url":@"wemeet://",@"symbol":@"video.fill",@"color":@"0066FF"},
        @{@"name":@"夸克",@"url":@"quark://",@"symbol":@"safari.fill",@"color":@"6C5CE7"},
        @{@"name":@"UC浏览器",@"url":@"ucbrowser://",@"symbol":@"safari.fill",@"color":@"FF6A00"},
        @{@"name":@"有道词典",@"url":@"yddict://",@"symbol":@"character.book.closed.fill",@"color":@"E60012"},
        @{@"name":@"App Store",@"url":@"itms-apps://",@"symbol":@"app.badge.fill",@"color":@"0A84FF"},
        @{@"name":@"设置",@"url":@"App-Prefs://",@"symbol":@"gearshape.fill",@"color":@"8E8E93"},
        @{@"name":@"相机",@"url":@"camera://",@"symbol":@"camera.fill",@"color":@"007AFF"},
    ];
}

@interface InstalledVC : UITableViewController
@property (nonatomic, strong) NSMutableArray *actions;
@property (nonatomic, strong) NSArray *found;
@property (nonatomic, copy) void (^onChange)(void);
@end
@implementation InstalledVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"已安装";
    self.tableView.rowHeight = 60;
    self.tableView.backgroundColor = CNCNCanvas();
    NSMutableArray *f = [NSMutableArray array];
    for (NSDictionary *a in PinInstalledCatalog()) {
        NSURL *u = [NSURL URLWithString:a[@"url"]];
        if (u && [[UIApplication sharedApplication] canOpenURL:u]) [f addObject:a];
    }
    self.found = f;
    UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(16,6,self.view.bounds.size.width-32,20)];
    hdr.numberOfLines = 1; hdr.font = [UIFont systemFontOfSize:12]; hdr.textColor = CNCNSecondary();
    hdr.text = f.count
        ? [NSString stringWithFormat:@"%lu 个", (unsigned long)f.count]
        : @"没探到";
    UIView *hv = [[UIView alloc] initWithFrame:CGRectMake(0,0,0,32)];
    [hv addSubview:hdr];
    self.tableView.tableHeaderView = hv;
}
- (BOOL)alreadyAdded:(NSDictionary *)a {
    for (NSDictionary *x in self.actions)
        if ([x[@"url"] isEqualToString:a[@"url"]] && [x[@"inWidget"] boolValue]) return YES;
    return NO;
}
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return self.found.count ? (NSInteger)self.found.count : 1;
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    PinCell *c = [t dequeueReusableCellWithIdentifier:@"i"] ?: [[PinCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"i"];
    c.textLabel.font = [UIFont systemFontOfSize:17]; c.textLabel.textColor = CNCNInk();
    c.detailTextLabel.font = [UIFont systemFontOfSize:12]; c.detailTextLabel.textColor = CNCNSecondary();
    c.indentationWidth = 12; c.indentationLevel = 1;
    if (!self.found.count) {
        c.textLabel.text = @"没探到"; c.detailTextLabel.text = nil;
        c.imageView.image = nil; c.accessoryView = nil; c.accessoryType = UITableViewCellAccessoryNone;
        return c;
    }
    NSDictionary *a = self.found[ip.row];
    c.textLabel.text = a[@"name"]; c.detailTextLabel.text = a[@"url"];
    c.imageView.image = PinIconImage(a, 40);
    BOOL added = [self alreadyAdded:a];
    c.accessoryView = nil;
    c.accessoryType = added ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    c.tintColor = [UIColor systemGreenColor];
    return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (!self.found.count) return;
    NSDictionary *a = self.found[ip.row];
    if ([self alreadyAdded:a]) return;
    NSMutableDictionary *m = nil;
    for (NSMutableDictionary *x in self.actions)
        if ([x[@"url"] isEqualToString:a[@"url"]]) { m = x; break; }
    if (!m) {
        m = [a mutableCopy];
        m[@"id"] = [NSUUID UUID].UUIDString;
        [self.actions addObject:m];
    }
    m[@"inWidget"] = @YES;
    SaveActions(self.actions);
    if (self.onChange) self.onChange();
    [t reloadRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationNone];
    [self fetchIconFor:m];
}
// 顺带 App Store 取图标：按名称搜，取第一个结果 artwork，
// 下载缩 120 存 icon 再 SaveActions 同步；失败静默留符号图标。
- (void)fetchIconFor:(NSMutableDictionary *)m {
    if (m[@"icon"]) return;
    NSMutableArray *actions = self.actions;
    NSURLComponents *c = [NSURLComponents componentsWithString:@"https://itunes.apple.com/search"];
    c.queryItems = @[[NSURLQueryItem queryItemWithName:@"term" value:m[@"name"] ?: @""],
                     [NSURLQueryItem queryItemWithName:@"entity" value:@"software"],
                     [NSURLQueryItem queryItemWithName:@"country" value:@"CN"],
                     [NSURLQueryItem queryItemWithName:@"limit" value:@"5"]];
    __weak typeof(self) ws = self;
    [[[NSURLSession sharedSession] dataTaskWithURL:c.URL completionHandler:^(NSData *d, NSURLResponse *r, NSError *e) {
        NSString *art = nil;
        if (d) {
            id o = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
            NSArray *res = [o isKindOfClass:[NSDictionary class]] ? o[@"results"] : nil;
            if ([res isKindOfClass:[NSArray class]] && res.count && [res[0] isKindOfClass:[NSDictionary class]])
                art = [res[0][@"artworkUrl512"] isKindOfClass:[NSString class]] ? res[0][@"artworkUrl512"] : res[0][@"artworkUrl100"];
        }
        if (![art isKindOfClass:[NSString class]] || !art.length) return;
        [[[NSURLSession sharedSession] dataTaskWithURL:[NSURL URLWithString:art]
            completionHandler:^(NSData *d2, NSURLResponse *r2, NSError *e2) {
                UIImage *img = d2 ? [UIImage imageWithData:d2] : nil;
                if (!img) return;
                dispatch_async(dispatch_get_main_queue(), ^{
                    UIGraphicsBeginImageContextWithOptions(CGSizeMake(120,120), NO, 1);
                    [img drawInRect:CGRectMake(0,0,120,120)];
                    UIImage *small = UIGraphicsGetImageFromCurrentImageContext();
                    UIGraphicsEndImageContext();
                    if (!small) return;
                    NSString *b64 = [UIImageJPEGRepresentation(small, 0.85) base64EncodedStringWithOptions:0];
                    if (!b64.length) return;
                    m[@"icon"] = b64;
                    SaveActions(actions);
                    if (ws.onChange) ws.onChange();
                    [ws.tableView reloadData];
                });
            }] resume];
    }] resume];
}
@end


// v3.23 顶部已添加框：默认五列与小组件同尺寸，列数 3-6 可调；常规不显红减号，
// 编辑态才显；长按进编辑，编辑态长按拖动排序。
@interface PinGridCell : UICollectionViewCell
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UIButton *minusBtn;
@property (nonatomic, assign) CGFloat iconSize;
@end
@implementation PinGridCell
- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        self.iconView = [[UIImageView alloc] init];
        self.iconView.contentMode = UIViewContentModeScaleAspectFill;
        [self.contentView addSubview:self.iconView];
        self.nameLabel = [[UILabel alloc] init];
        self.iconSize = 44;
        UIFontDescriptor *fd = [[UIFontDescriptor preferredFontDescriptorWithTextStyle:UIFontTextStyleCaption2]
            fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
        self.nameLabel.font = [UIFont fontWithDescriptor:fd size:11];
        self.nameLabel.textColor = CNCNText();
        self.nameLabel.textAlignment = NSTextAlignmentCenter;
        self.nameLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self.contentView addSubview:self.nameLabel];
        self.minusBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        [self.minusBtn setImage:[UIImage systemImageNamed:@"minus.circle.fill"] forState:UIControlStateNormal];
        self.minusBtn.tintColor = [UIColor systemRedColor];
        self.minusBtn.backgroundColor = CNCNCanvas();
        self.minusBtn.layer.cornerRadius = 11;
        self.minusBtn.hidden = YES;
        [self.contentView addSubview:self.minusBtn];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat s = self.iconSize > 0 ? self.iconSize : 44;
    self.iconView.frame = CGRectMake((w-s)/2, 0, s, s);
    self.nameLabel.frame = CGRectMake(0, s+4, w, 16);
    self.minusBtn.frame = CGRectMake((w-s)/2-8, -6, 22, 22);
}
@end

@interface ListVC : UITableViewController <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) NSMutableArray *actions;
@property (nonatomic, strong) UIView *dock;
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) UIView *gridBox;
@property (nonatomic, strong) UILabel *gridEmpty;
@end
@implementation ListVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"快捷跳转";
    self.actions = LoadActions();
    // v3.15 首开强制推送：旧版已全部添加、升级后内容没变时，
    // v3.14 不 bump 不 reload，小组件一直读旧缓存。首开强制
    // bump ts+定向 reload 一次，之后恢复内容变才刷。
    NSUserDefaults *std = [NSUserDefaults standardUserDefaults];
    if (![std boolForKey:@"pin_sync_v315_forced"]) {
        SaveActionsForce(self.actions, YES);
        [std setBool:YES forKey:@"pin_sync_v315_forced"]; [std synchronize];
    } else {
        SaveActions(self.actions);
    }
    self.tableView.rowHeight = 60;
    self.tableView.backgroundColor = CNCNCanvas();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
    self.tableView.separatorInset = UIEdgeInsetsMake(0,72,0,0);
    self.tableView.contentInset = UIEdgeInsetsMake(0,0,24,0);
    self.tableView.sectionHeaderHeight = 8;
    self.tableView.sectionFooterHeight = 8;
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
- (NSArray *)addedActions {
    NSMutableArray *r = [NSMutableArray array];
    for (NSDictionary *a in self.actions) if ([a[@"inWidget"] boolValue]) [r addObject:a];
    return r;
}
- (NSArray *)unaddedActions {
    NSMutableArray *r = [NSMutableArray array];
    for (NSDictionary *a in self.actions) if (![a[@"inWidget"] boolValue]) [r addObject:a];
    return r;
}
- (void)buildHeader {
    CGFloat w = UIScreen.mainScreen.bounds.size.width;
    NSUInteger n = [self addedActions].count;
    NSInteger cols = PinClampColumns(gColumns);
    CGFloat boxW = w - 32;
    CGFloat itemW = (boxW - 12 - (cols - 1) * 12) / cols;
    CGFloat iconS = MIN(44, itemW - 8);
    CGFloat itemH = iconS + 22;
    NSUInteger rows = n ? (n + cols - 1) / cols : 1;
    CGFloat boxH = rows * itemH + (rows - 1) * 12 + 16;
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0,0,w,boxH+24)];
    hdr.backgroundColor = CNCNCanvas();
    self.gridBox = [[UIView alloc] initWithFrame:CGRectMake(16,12,boxW,boxH)];
    self.gridBox.backgroundColor = CNCNSurface();
    self.gridBox.layer.cornerRadius = 20;
    self.gridBox.layer.cornerCurve = @"continuous";
    [hdr addSubview:self.gridBox];
    UICollectionViewFlowLayout *fl = [[UICollectionViewFlowLayout alloc] init];
    fl.itemSize = CGSizeMake(itemW, itemH);
    fl.minimumInteritemSpacing = 12;
    fl.minimumLineSpacing = 12;
    fl.sectionInset = UIEdgeInsetsMake(8,6,8,6);
    self.grid = [[UICollectionView alloc] initWithFrame:self.gridBox.bounds collectionViewLayout:fl];
    self.grid.backgroundColor = [UIColor clearColor];
    self.grid.dataSource = self;
    self.grid.delegate = self;
    self.grid.scrollEnabled = NO;
    [self.grid registerClass:[PinGridCell class] forCellWithReuseIdentifier:@"g"];
    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(gridLongPress:)];
    lp.minimumPressDuration = 0.35;
    [self.grid addGestureRecognizer:lp];
    [self.gridBox addSubview:self.grid];
    self.gridEmpty = [[UILabel alloc] initWithFrame:self.gridBox.bounds];
    self.gridEmpty.text = @"暂无";
    self.gridEmpty.font = [UIFont systemFontOfSize:13];
    self.gridEmpty.textColor = CNCNSecondary();
    self.gridEmpty.textAlignment = NSTextAlignmentCenter;
    self.gridEmpty.hidden = n > 0;
    [self.gridBox addSubview:self.gridEmpty];
    self.tableView.tableHeaderView = hdr;
    [self.grid reloadData];
}
- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)s {
    return (NSInteger)[self addedActions].count;
}
- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    PinGridCell *c = [cv dequeueReusableCellWithReuseIdentifier:@"g" forIndexPath:ip];
    NSDictionary *a = [self addedActions][ip.item];
    CGFloat bw = self.gridBox.bounds.size.width;
    NSInteger cols = PinClampColumns(gColumns);
    CGFloat itemW = (bw - 12 - (cols - 1) * 12) / cols;
    c.iconSize = MIN(44, itemW - 8);
    c.iconView.image = PinIconImage(a, c.iconSize);
    c.nameLabel.text = a[@"name"];
    c.minusBtn.hidden = !self.editing;
    c.minusBtn.tag = ip.item;
    [c.minusBtn removeTarget:nil action:NULL forControlEvents:UIControlEventTouchUpInside];
    [c.minusBtn addTarget:self action:@selector(gridMinusTap:) forControlEvents:UIControlEventTouchUpInside];
    return c;
}
- (void)removeAddedAt:(NSInteger)item {
    NSArray *added = [self addedActions];
    if (item < 0 || item >= (NSInteger)added.count) return;
    NSMutableDictionary *a = added[item];
    a[@"inWidget"] = @NO;
    SaveActions(self.actions);
    [self buildHeader];
    [self.tableView reloadData];
}
- (void)gridMinusTap:(UIButton *)b { [self removeAddedAt:b.tag]; }
- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)ip {
    if (self.editing) { [self removeAddedAt:ip.item]; return; }
    NSURL *u = [NSURL URLWithString:[self addedActions][ip.item][@"url"]];
    if (u) [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
}
- (void)gridLongPress:(UILongPressGestureRecognizer *)g {
    NSIndexPath *ip = [self.grid indexPathForItemAtPoint:[g locationInView:self.grid]];
    if (!self.editing) {
        if (g.state == UIGestureRecognizerStateBegan && ip) [self setEditing:YES animated:YES];
        return;
    }
    switch (g.state) {
        case UIGestureRecognizerStateBegan:
            if (ip) [self.grid beginInteractiveMovementForItemAtIndexPath:ip];
            break;
        case UIGestureRecognizerStateChanged:
            [self.grid updateInteractiveMovementTargetPosition:[g locationInView:self.grid]];
            break;
        case UIGestureRecognizerStateEnded:
            [self.grid endInteractiveMovement];
            break;
        default:
            [self.grid cancelInteractiveMovement];
            break;
    }
}
- (BOOL)collectionView:(UICollectionView *)cv canMoveItemAtIndexPath:(NSIndexPath *)ip { return self.editing; }
- (void)collectionView:(UICollectionView *)cv moveItemAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    NSMutableArray *added = [[self addedActions] mutableCopy];
    id a = added[from.item];
    [added removeObjectAtIndex:from.item];
    [added insertObject:a atIndex:to.item];
    NSUInteger k = 0;
    for (NSUInteger i = 0; i < self.actions.count; i++)
        if ([self.actions[i][@"inWidget"] boolValue]) self.actions[i] = added[k++];
    SaveActions(self.actions);
}
- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
    [super setEditing:editing animated:animated];
    [self.grid reloadData];
}
- (void)buildDock {
    // v2.3 简约版去掉悬浮 dock，保留空实现兼容各处调用
    [self.dock removeFromSuperview];
    self.dock = nil;
}
// 查桌面小组件种类，状态行明示：v3.2 只剩 URL 小组件 kind PinWidget；
// 还留着直跳旧位（PinWidgetDirectV31/PinWidgetDirect）已失效，提示删掉重加
- (void)refreshWidgetStatus {}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self buildHeader];
    [self.tableView reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return s == 0 ? (NSInteger)[self unaddedActions].count : 3;
}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    return nil;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    if (s != 1) return nil;
    return @"版本 3.35";
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    PinCell *c = [t dequeueReusableCellWithIdentifier:@"c"] ?: [[PinCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    c.textLabel.font = [UIFont systemFontOfSize:17]; c.textLabel.textColor = CNCNInk();
    c.detailTextLabel.font = [UIFont systemFontOfSize:12]; c.detailTextLabel.textColor = CNCNSecondary();
    c.indentationWidth = 12; c.indentationLevel = 1;
    c.backgroundColor = CNCNSurface();
    if (ip.section == 1) {
        c.textLabel.text = ip.row == 0 ? @"已安装" : (ip.row == 1 ? @"添加动作" : @"列数");
        c.detailTextLabel.text = nil;
        c.imageView.image = [UIImage systemImageNamed:ip.row == 0 ? @"square.grid.2x2.fill" : (ip.row == 1 ? @"plus.circle.fill" : @"rectangle.grid.3x2.fill")];
        if (ip.row == 2) {
            UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"3",@"4",@"5",@"6"]];
            seg.selectedSegmentIndex = PinClampColumns(gColumns) - 3;
            seg.frame = CGRectMake(0,0,150,32);
            [seg addTarget:self action:@selector(columnsChanged:) forControlEvents:UIControlEventValueChanged];
            c.accessoryView = seg; c.accessoryType = UITableViewCellAccessoryNone;
            c.selectionStyle = UITableViewCellSelectionStyleNone;
        } else {
            c.accessoryView = nil; c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            c.selectionStyle = UITableViewCellSelectionStyleDefault;
        }
        return c;
    }
    NSDictionary *a = [self unaddedActions][ip.row];
    c.textLabel.text = a[@"name"];
    c.detailTextLabel.text = a[@"url"];
    c.imageView.image = PinIconImage(a, 40);
    // 右侧绿色 +/✓ 添加移除（v2.6 路）+ ⓘ 编辑
    UIView *acc = [[UIView alloc] initWithFrame:CGRectMake(0,0,72,36)];
    UIButton *togB = [UIButton buttonWithType:UIButtonTypeSystem];
    togB.frame = CGRectMake(0,3,36,30);
    [togB setImage:[UIImage systemImageNamed:@"plus.circle.fill"] forState:UIControlStateNormal];
    togB.tintColor = [UIColor systemGreenColor];
    togB.tag = (NSInteger)[self.actions indexOfObject:a];
    [togB addTarget:self action:@selector(toggleTap:) forControlEvents:UIControlEventTouchUpInside];
    [acc addSubview:togB];
    UIButton *infoB = [UIButton buttonWithType:UIButtonTypeSystem];
    infoB.frame = CGRectMake(36,3,36,30);
    [infoB setImage:[UIImage systemImageNamed:@"info.circle"] forState:UIControlStateNormal];
    infoB.tintColor = CNCNSecondary();
    infoB.tag = (NSInteger)[self.actions indexOfObject:a];
    [infoB addTarget:self action:@selector(infoTap:) forControlEvents:UIControlEventTouchUpInside];
    [acc addSubview:infoB];
    c.accessoryView = acc;
    c.accessoryType = UITableViewCellAccessoryNone;
    return c;
}
- (void)columnsChanged:(UISegmentedControl *)seg {
    gColumns = PinClampColumns(seg.selectedSegmentIndex + 3);
    SaveActionsForce(self.actions, YES); // 列数进信封并立刻 reload 小组件
    [self buildHeader];
}
- (void)infoTap:(UIButton *)b { [self editIndex:b.tag]; }
- (void)toggleTap:(UIButton *)b {
    NSMutableDictionary *a = self.actions[b.tag];
    a[@"inWidget"] = @YES;
    SaveActions(self.actions);
    [self buildHeader];
    [self.tableView reloadData];
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 1) {
        if (ip.row == 2) return;
        if (ip.row == 0) {
            InstalledVC *vc = [[InstalledVC alloc] initWithStyle:UITableViewStylePlain];
            vc.actions = self.actions;
            __weak typeof(self) ws = self;
            vc.onChange = ^{ [ws buildHeader]; [ws.tableView reloadData]; };
            [self.navigationController pushViewController:vc animated:YES];
        } else [self add];
        return;
    }
    NSURL *u = [NSURL URLWithString:[self unaddedActions][ip.row][@"url"]];
    if (u) [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:^(BOOL ok) {
        if (!ok) {
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"打不开" message:@"无对应 App" preferredStyle:UIAlertControllerStyleAlert];
            [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:ac animated:YES completion:nil];
        }
    }];
}
- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 0; }
- (BOOL)tableView:(UITableView *)t canMoveRowAtIndexPath:(NSIndexPath *)ip { return NO; }

- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)s forRowAtIndexPath:(NSIndexPath *)ip {
    if (s == UITableViewCellEditingStyleDelete && ip.section == 0) {
        [self.actions removeObject:[self unaddedActions][ip.row]]; SaveActions(self.actions);
        [t deleteRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationAutomatic];
        [self buildHeader];
    }
}
- (void)add { [self editIndex:-1]; }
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
@property (nonatomic, strong) UIWindowScene *windowScene;
@property (nonatomic, strong) NSURL *pendingURL;
@property (nonatomic, assign) NSTimeInterval pendingAt;
@property (nonatomic, assign) NSInteger openAttempts;
@property (nonatomic, assign) BOOL openInFlight;
@property (nonatomic, assign) NSTimeInterval openStartedAt;
@property (nonatomic, assign) NSInteger jumpGeneration;
@property (nonatomic, strong) UIView *coverView;
@property (nonatomic, assign) BOOL uiBuilt;
@property (nonatomic, copy) NSString *lastJumpKey;
@property (nonatomic, assign) NSTimeInterval lastJumpAt;
- (void)handleJumpURL:(NSURL *)url;
- (void)handleDidBecomeActive;
- (void)buildUI;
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
    if (!self.window) {
        if (!self.windowScene) return;
        self.window = [[UIWindow alloc] initWithWindowScene:self.windowScene];
        self.window.backgroundColor = LaunchColor();
    }
    if (!self.uiBuilt) {
        self.uiBuilt = YES;
        ListVC *vc = [[ListVC alloc] initWithStyle:UITableViewStyleInsetGrouped];
        self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:vc];
    }
    [self hideCover];
    [self.window makeKeyAndVisible];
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
    // v3.16 快路：去重/解析不分配 NSDate/NSURLComponents，拿到目标立刻跳
    NSTimeInterval now = PinNow();
    NSString *key = url.absoluteString;
    if ([self.lastJumpKey isEqualToString:key] && now - self.lastJumpAt < 1) return;
    self.lastJumpKey = key;
    self.lastJumpAt = now;
    NSURL *target = nil;
    if ([url.scheme isEqualToString:@"pinwidget"]) {
        NSRange r = [key rangeOfString:@"?u="];
        if (r.location == NSNotFound) r = [key rangeOfString:@"&u="];
        if (r.location != NSNotFound) {
            NSString *enc = [key substringFromIndex:r.location + r.length];
            NSRange amp = [enc rangeOfString:@"&"];
            if (amp.location != NSNotFound) enc = [enc substringToIndex:amp.location];
            NSString *dec = [enc stringByRemovingPercentEncoding];
            if (dec.length) target = [NSURL URLWithString:dec];
        }
    } else if (url.scheme.length) {
        target = url;
    }
    if (!target) { [self buildUI]; return; }
    // v3.18 单飞：新目标开新一代，旧回调不得清新 pending
    self.jumpGeneration++;
    self.openInFlight = NO;
    self.pendingURL = target;
    self.pendingAt = now;
    self.openAttempts = 0;
    // 热启动不盖层直接跳（同色底已够，盖层还要建视图加一帧）；
    // 冷启动连窗口都没建。不等 active 立刻发起，太早被拒 didBecomeActive 补
    [self openPending];
}
- (void)handleDidBecomeActive {
    // pending 超过 3 秒说明是上次转跳的残留（手动打开 App），丢掉不乱跳
    if (self.pendingURL && PinNow() - self.pendingAt > 3) {
        self.pendingURL = nil;
        [self buildUI];
        PinSyncForeground();
        return;
    }
    if (self.pendingURL) {
        // v3.18：首跳还在飞（回调未回）不补跳——旧版这里无条件补，
        // 冷启动 willConnect 已跳、didBecomeActive 紧接着又跳 = 跳两遍。
        // 只在明确失败（回调清 inFlight）或超时 2 秒未回调时才补。
        if (self.openInFlight && PinNow() - self.openStartedAt < 2) return;
        self.openInFlight = NO;
        [self openPending];
        return;
    } // 转跳中：不建 UI、不刷小组件
    // 非转跳（手动打开/转跳成功后切回来）：这时才建界面+同步
    [self buildUI];
    PinSyncForeground();
}
- (void)openPending {
    NSURL *u = self.pendingURL;
    if (!u || self.openInFlight) return; // 单飞：在飞不重发
    self.openInFlight = YES;
    self.openStartedAt = PinNow();
    NSInteger gen = self.jumpGeneration;
    self.openAttempts++;
    __weak typeof(self) ws = self;
    static NSDictionary *opts; if (!opts) opts = @{};
    [[UIApplication sharedApplication] openURL:u options:opts completionHandler:^(BOOL ok) {
        if (gen != ws.jumpGeneration) return; // 旧一代回调，丢弃
        ws.openInFlight = NO;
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
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"打不开" message:u.absoluteString preferredStyle:UIAlertControllerStyleAlert];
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
    ad.windowScene = (UIWindowScene *)scene;
    NSURL *u = options.URLContexts.anyObject.URL;
    if (u) {
        // v3.16 冷启动转跳：不建窗口/空根视图/同色底，拿到目标立刻跳；
        // 窗口推迟到 buildUI（确认非转跳/切回来/打不开）才建
        [ad handleJumpURL:u];
    } else {
        [ad buildUI];
        self.window = ad.window;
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
