#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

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
static NSUserDefaults *GroupDefaults(void) {
    if (![[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:kGroup]) return nil;
    return [[NSUserDefaults alloc] initWithSuiteName:kGroup];
}
static NSMutableArray *LoadActions(void) {
    NSData *d = [GroupDefaults() dataForKey:kKey] ?: [[NSUserDefaults standardUserDefaults] dataForKey:kKey];
    if (d) {
        id list = [NSJSONSerialization JSONObjectWithData:d options:NSJSONReadingMutableContainers error:nil];
        if ([list isKindOfClass:[NSArray class]] && [list count]) return list;
    }
    return [PinDefaults() mutableCopy];
}
static void SaveActions(NSArray *list) {
    NSData *d = [NSJSONSerialization dataWithJSONObject:list options:0 error:nil];
    [GroupDefaults() setObject:d forKey:kKey];
    [[NSUserDefaults standardUserDefaults] setObject:d forKey:kKey];
    // WidgetCenter 是 Swift 类，运行时调 reloadAllTimelines
    Class wc = NSClassFromString(@"WidgetKit.WidgetCenter") ?: NSClassFromString(@"CHWidgetCenter");
    id shared = [wc respondsToSelector:@selector(shared)] ? [wc performSelector:@selector(shared)] : nil;
    if ([shared respondsToSelector:@selector(reloadAllTimelines)])
        [shared performSelector:@selector(reloadAllTimelines)];
}
static UIColor *HexColor(NSString *hex) {
    unsigned v = 0;
    [[NSScanner scannerWithString:hex ?: @"007AFF"] scanHexInt:&v];
    return [UIColor colorWithRed:((v>>16)&0xff)/255.0 green:((v>>8)&0xff)/255.0 blue:(v&0xff)/255.0 alpha:1];
}

@interface ListVC : UITableViewController
@property (nonatomic, strong) NSMutableArray *actions;
@end
@implementation ListVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"快捷跳转";
    self.actions = LoadActions();
    self.tableView.rowHeight = 60;
    self.tableView.backgroundColor = [UIColor colorWithRed:0.96 green:0.97 blue:0.99 alpha:1];
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0,0,0,96)];
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = CGRectMake(16,8,UIScreen.mainScreen.bounds.size.width-32,80);
    g.colors = @[(id)[UIColor colorWithRed:0.35 green:0.35 blue:0.95 alpha:1].CGColor,(id)[UIColor colorWithRed:0.65 green:0.30 blue:0.95 alpha:1].CGColor];
    g.startPoint = CGPointMake(0,0); g.endPoint = CGPointMake(1,1); g.cornerRadius = 20;
    [hdr.layer addSublayer:g];
    UILabel *hl = [[UILabel alloc] initWithFrame:CGRectMake(36,24,300,28)];
    hl.text = @"快捷跳转"; hl.font = [UIFont boldSystemFontOfSize:22]; hl.textColor = UIColor.whiteColor;
    [hdr addSubview:hl];
    UILabel *hs = [[UILabel alloc] initWithFrame:CGRectMake(36,54,300,20)];
    hs.text = @"桌面小组件 · 点图标直达"; hs.font = [UIFont systemFontOfSize:13]; hs.textColor = [UIColor colorWithWhite:1 alpha:0.85];
    [hdr addSubview:hs];
    self.tableView.tableHeaderView = hdr;
    self.navigationItem.rightBarButtonItems = @[
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(add)],
        self.editButtonItem];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return s == 0 ? (NSInteger)self.actions.count : 1;
}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    return s == 0 ? @"动作（点按测试跳转，编辑模式拖动排序）" : nil;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    if (s != 1) return nil;
    NSString *warn = GroupDefaults() ? @"" : @"App Group 未生效（签名工具去掉了），小组件只能显示默认动作，编辑不会同步。换带 App Group 的证书签可解决。\n";
    return [warn stringByAppendingString:@"桌面长按添加「快捷跳转」小组件即可。版本 1.3"];
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *c = [t dequeueReusableCellWithIdentifier:@"c"] ?: [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    if (ip.section == 1) {
        c.textLabel.text = @"添加动作"; c.detailTextLabel.text = nil; c.imageView.image = [UIImage systemImageNamed:@"plus.circle.fill"];
        return c;
    }
    NSDictionary *a = self.actions[ip.row];
    c.textLabel.text = a[@"name"];
    c.detailTextLabel.text = a[@"url"];
    c.imageView.image = [UIImage systemImageNamed:a[@"symbol"] ?: @"app.fill"];
    c.imageView.tintColor = HexColor(a[@"color"]);
    c.accessoryType = UITableViewCellAccessoryDetailButton;
    return c;
}
- (void)tableView:(UITableView *)t didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [t deselectRowAtIndexPath:ip animated:YES];
    if (ip.section == 1) { [self add]; return; }
    NSURL *u = [NSURL URLWithString:self.actions[ip.row][@"url"]];
    if (u) [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:^(BOOL ok) {
        if (!ok) {
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"打不开" message:@"这个 URL 没有对应的 App，或 scheme 写错了" preferredStyle:UIAlertControllerStyleAlert];
            [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:ac animated:YES completion:nil];
        }
    }];
}
- (void)tableView:(UITableView *)t accessoryButtonTappedForRowWithIndexPath:(NSIndexPath *)ip {
    [self editIndex:ip.row];
}
- (BOOL)tableView:(UITableView *)t canEditRowAtIndexPath:(NSIndexPath *)ip { return ip.section == 0; }
- (void)tableView:(UITableView *)t commitEditingStyle:(UITableViewCellEditingStyle)s forRowAtIndexPath:(NSIndexPath *)ip {
    if (s == UITableViewCellEditingStyleDelete) {
        [self.actions removeObjectAtIndex:ip.row]; SaveActions(self.actions);
        [t deleteRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationAutomatic];
    }
}
- (void)tableView:(UITableView *)t moveRowAtIndexPath:(NSIndexPath *)f toIndexPath:(NSIndexPath *)to {
    id a = self.actions[f.row];
    [self.actions removeObjectAtIndex:f.row];
    [self.actions insertObject:a atIndex:to.row];
    SaveActions(self.actions);
}
- (void)add { [self editIndex:-1]; }
- (void)editIndex:(NSInteger)idx {
    NSDictionary *old = idx >= 0 ? self.actions[idx] : @{@"name":@"",@"url":@"",@"symbol":@"app.fill",@"color":@"007AFF"};
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:idx>=0?@"编辑动作":@"添加动作" message:@"图标填 SF Symbol 名，颜色填十六进制" preferredStyle:UIAlertControllerStyleAlert];
    NSArray *fields = @[@"名称",@"URL Scheme，如 weixin://",@"图标，如 message.fill",@"颜色，如 07C160"];
    NSArray *keys = @[@"name",@"url",@"symbol",@"color"];
    for (NSUInteger i = 0; i < fields.count; i++) {
        [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
            tf.placeholder = fields[i]; tf.text = old[keys[i]];
            tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
            tf.autocorrectionType = UITextAutocorrectionTypeNo;
        }];
    }
    __weak typeof(self) ws = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        NSMutableDictionary *a = [NSMutableDictionary dictionary];
        a[@"id"] = old[@"id"] ?: [NSUUID UUID].UUIDString;
        for (NSUInteger i = 0; i < keys.count; i++) a[keys[i]] = ac.textFields[i].text ?: @"";
        if (![a[@"name"] length] || ![a[@"url"] length]) return;
        if (idx >= 0) ws.actions[idx] = a; else [ws.actions addObject:a];
        SaveActions(ws.actions);
        [ws.tableView reloadData];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}
@end

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) NSURL *pendingURL;
- (void)handleJumpURL:(NSURL *)url;
@end
@implementation AppDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)o {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    ListVC *vc = [[ListVC alloc] initWithStyle:UITableViewStyleInsetGrouped];
    self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:vc];
    [self.window makeKeyAndVisible];
    NSURL *u = o[UIApplicationLaunchOptionsURLKey];
    if (u) [self handleJumpURL:u];
    return YES;
}
// 小组件点按：系统把 pinwidget://open?u=<目标> 交给主 App，这里解出目标再转跳。
// 上一版小组件直接塞外 App 的 scheme、主 App 又没这个处理，点按就闪退/没反应。
- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary *)options {
    [self handleJumpURL:url];
    return YES;
}
- (void)handleJumpURL:(NSURL *)url {
    NSURL *target = nil;
    if ([url.scheme isEqualToString:@"pinwidget"]) {
        for (NSURLQueryItem *q in [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO].queryItems) {
            if ([q.name isEqualToString:@"u"] && q.value.length) target = [NSURL URLWithString:q.value];
        }
    } else if (url.scheme.length) {
        target = url;
    }
    if (!target) return;
    self.pendingURL = target;
    if ([UIApplication sharedApplication].applicationState == UIApplicationStateActive) [self openPending];
}
- (void)applicationDidBecomeActive:(UIApplication *)app { [self openPending]; }
- (void)openPending {
    NSURL *u = self.pendingURL;
    if (!u) return;
    self.pendingURL = nil;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:^(BOOL ok) {
            if (ok) return;
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"打不开" message:[NSString stringWithFormat:@"%@ 没有对应的 App，或 scheme 写错了", u.absoluteString] preferredStyle:UIAlertControllerStyleAlert];
            [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
            UIViewController *root = [UIApplication sharedApplication].windows.firstObject.rootViewController;
            [root presentViewController:ac animated:YES completion:nil];
        }];
    });
}
@end
int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class])); }
}
