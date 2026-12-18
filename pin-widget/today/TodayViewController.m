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
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <unistd.h>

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
@property (nonatomic, assign) NSInteger columns;
@end

@implementation PinTodayViewController

// v3.5 与主 App 同一份信封存档 {ts, actions}：group defaults/group 容器
// 文件/自己沙盒缓存认最新；App Group 被签名去掉时直连主 App 本机同步口
// 127.0.0.1:18923 取最新并缓存。无存档返回空（显示添加提示），永不回
// 默认 8 个——v3.4 删空后还冒默认就是读不到共享存档又回默认。
- (NSDictionary *)parseEnvelope:(NSData *)d {
    if (!d) return nil;
    id o = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
    if ([o isKindOfClass:[NSDictionary class]] && [o[@"actions"] isKindOfClass:[NSArray class]]) {
        NSInteger c = [o[@"columns"] integerValue]; if (!c) c = 5;
        if (c < 3) c = 3; if (c > 6) c = 6;
        return @{@"ts": @([o[@"ts"] doubleValue]), @"actions": o[@"actions"],
                 @"columns": @(c)};
    }
    if ([o isKindOfClass:[NSArray class]]) return @{@"ts": @0, @"actions": o};
    return nil;
}
- (NSDictionary *)fetchLocal {
    // v3.14 裸 socket 短超时 0.8s（同桌面小组件），连不上用缓存
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return nil;
    struct timeval tv = {0, 800000};
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));
    struct sockaddr_in addr = {0};
    addr.sin_family = AF_INET; addr.sin_port = htons(18923);
    addr.sin_addr.s_addr = inet_addr("127.0.0.1");
    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0) { close(fd); return nil; }
    const char *req = "GET /actions HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n";
    (void)send(fd, req, strlen(req), 0);
    NSMutableData *data = [NSMutableData data];
    char buf[16384]; ssize_t n;
    while ((n = recv(fd, buf, sizeof(buf), 0)) > 0) {
        [data appendBytes:buf length:(NSUInteger)n];
        if (data.length > 4000000) break;
    }
    close(fd);
    NSRange sep = [data rangeOfData:[@"\r\n\r\n" dataUsingEncoding:NSUTF8StringEncoding]
                            options:0 range:NSMakeRange(0, data.length)];
    if (sep.location == NSNotFound) return nil;
    NSData *got = [data subdataWithRange:NSMakeRange(NSMaxRange(sep), data.length - NSMaxRange(sep))];
    NSDictionary *e = [self parseEnvelope:got];
    if (!e) return nil;
    // v3.15：直连取到即主 App 真值，无条件缓存采用，不比 ts
    // （旧缓存 ts 更大时 v3.14 丢新存档，小组件只剩旧状态）
    NSUserDefaults *std = [NSUserDefaults standardUserDefaults];
    [std setObject:got forKey:@"pin_actions_v2"];
    [std synchronize];
    return e;
}
- (NSArray<NSDictionary *> *)loadActions {
    NSDictionary *live = [self fetchLocal];
    if (live) {
        self.columns = [live[@"columns"] integerValue]; if (!self.columns) self.columns = 5;
        NSMutableArray *out = [NSMutableArray array];
        for (id a in live[@"actions"]) {
            if (![a isKindOfClass:[NSDictionary class]]) continue;
            id inW = a[@"inWidget"];
            if ([inW isKindOfClass:[NSNumber class]] && ![inW boolValue]) continue;
            [out addObject:a];
        }
        return out;
    }
    NSUserDefaults *g = [[NSUserDefaults alloc] initWithSuiteName:@"group.com.donk.pinwidget"];
    NSUserDefaults *std = [NSUserDefaults standardUserDefaults];
    NSURL *container = [[NSFileManager defaultManager]
        containerURLForSecurityApplicationGroupIdentifier:@"group.com.donk.pinwidget"];
    NSData *fileData = container
        ? [NSData dataWithContentsOfURL:[container URLByAppendingPathComponent:@"pin_actions_v2.json"]] : nil;
    NSArray *datas = @[[g dataForKey:@"pin_actions_v2"] ?: [NSNull null],
                       fileData ?: [NSNull null],
                       [std dataForKey:@"pin_actions_v2"] ?: [NSNull null],
                       [g dataForKey:@"pin_actions_v1"] ?: [NSNull null],
                       [std dataForKey:@"pin_actions_v1"] ?: [NSNull null]];
    NSDictionary *best = nil;
    for (id d in datas) {
        if (![d isKindOfClass:[NSData class]]) continue;
        NSDictionary *e = [self parseEnvelope:d];
        if (e && (!best || [e[@"ts"] doubleValue] > [best[@"ts"] doubleValue])) best = e;
    }
    if (!best) return @[];
    self.columns = [best[@"columns"] integerValue]; if (!self.columns) self.columns = 5;
    NSMutableArray *out = [NSMutableArray array];
    for (id a in best[@"actions"]) {
        if (![a isKindOfClass:[NSDictionary class]]) continue;
        id inW = a[@"inWidget"];
        if ([inW isKindOfClass:[NSNumber class]] && ![inW boolValue]) continue;
        [out addObject:a];
    }
    return out;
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
    NSInteger cols = MAX(3, MIN(6, self.columns ?: 5));
    NSInteger limit = self.expanded ? cols * 4 : cols * 2; // 收起 2 行、展开 4 行
    return MIN((NSInteger)self.actions.count, limit);
}

- (void)reload {
    self.actions = [self loadActions];
    for (UIButton *b in self.cells) [b removeFromSuperview];
    [self.cells removeAllObjects];
    NSInteger n = [self visibleCount];
    if (n == 0) {
        UILabel *l = [[UILabel alloc] init];
        l.text = @"暂无动作";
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
        l.font = [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        l.textColor = UIColor.labelColor;
        l.textAlignment = NSTextAlignmentCenter;
        l.lineBreakMode = NSLineBreakByTruncatingTail;
        [b addSubview:l];
        [self.view addSubview:b];
        [self.cells addObject:b];
    }
    NSInteger cols = MAX(3, MIN(6, self.columns ?: 5));
    NSInteger rows = MAX(1, (n + cols - 1) / cols);
    CGFloat w = self.view.bounds.size.width > 0 ? self.view.bounds.size.width : 350;
    CGFloat itemW = (w - 12 - (cols - 1) * 12) / cols;
    CGFloat icon = MIN(44, itemW - 8);
    self.preferredContentSize = CGSizeMake(0, rows * (icon + 22) + (rows - 1) * 12 + 16);
    [self.view setNeedsLayout];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    if (w <= 0) return;
    NSInteger cols = MAX(3, MIN(6, self.columns ?: 5));
    CGFloat itemW = (w - 12 - (cols - 1) * 12) / cols;
    CGFloat icon = MIN(44, itemW - 8);
    CGFloat cellH = icon + 22;
    for (UIButton *b in self.cells) {
        if (b.tag == 999) { b.frame = self.view.bounds; continue; }
        NSInteger i = b.tag;
        b.frame = CGRectMake(6 + (i % cols) * (itemW + 12), 8 + (i / cols) * (cellH + 12), itemW, cellH);
        UIImageView *iv = [b viewWithTag:1];
        iv.frame = CGRectMake((itemW - icon) / 2, 0, icon, icon);
        iv.layer.cornerRadius = 12;
        UILabel *l = [b viewWithTag:2];
        l.frame = CGRectMake(0, icon + 4, itemW, 16);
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
