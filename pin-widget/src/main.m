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


// 列表/预览小图标（照启动器样式）：36pt 圆角方块，自定义图裁进圆角，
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
    self.view.backgroundColor = [UIColor colorWithRed:0.96 green:0.97 blue:0.99 alpha:1];
    self.title = self.action[@"name"] ? @"编辑动作" : @"添加动作";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"保存" style:UIBarButtonItemStyleDone target:self action:@selector(save)];
    NSArray *labels = @[@"名称（小组件图标下显示的名字）",@"URL（点按跳转地址，如 weixin://）",@"图标（SF Symbol 名，选了自定义图片则优先用图片）",@"颜色（图标底色，十六进制，如 07C160）"];
    NSArray *keys = @[@"name",@"url",@"symbol",@"color"];
    NSMutableArray *fs = [NSMutableArray array];
    CGFloat y = 110;
    for (NSUInteger i = 0; i < labels.count; i++) {
        UILabel *l = [[UILabel alloc] initWithFrame:CGRectMake(20,y,self.view.bounds.size.width-40,20)];
        l.text = labels[i]; l.font = [UIFont systemFontOfSize:13]; l.textColor = UIColor.grayColor;
        [self.view addSubview:l];
        UITextField *tf = [[UITextField alloc] initWithFrame:CGRectMake(20,y+22,self.view.bounds.size.width-40,40)];
        tf.text = self.action[keys[i]]; tf.backgroundColor = UIColor.whiteColor; tf.layer.cornerRadius = 10;
        tf.leftView = [[UIView alloc] initWithFrame:CGRectMake(0,0,10,1)]; tf.leftViewMode = UITextFieldViewModeAlways;
        tf.autocapitalizationType = UITextAutocapitalizationTypeNone; tf.autocorrectionType = UITextAutocorrectionTypeNo;
        [self.view addSubview:tf]; [fs addObject:tf];
        y += 74;
    }
    self.fields = fs;
    self.preview = [[UIImageView alloc] initWithFrame:CGRectMake(20,y+6,56,56)];
    self.preview.layer.cornerRadius = 14; self.preview.clipsToBounds = YES; self.preview.contentMode = UIViewContentModeScaleAspectFill;
    self.preview.backgroundColor = UIColor.whiteColor;
    if (self.action[@"icon"]) self.preview.image = [UIImage imageWithData:[[NSData alloc] initWithBase64EncodedString:self.action[@"icon"] options:0]];
    [self.view addSubview:self.preview];
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(90,y+16,220,36);
    [b setTitle:@"从相册选自定义图标" forState:UIControlStateNormal];
    [b addTarget:self action:@selector(pick) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:b];
    UILabel *note = [[UILabel alloc] initWithFrame:CGRectMake(20,y+72,self.view.bounds.size.width-40,40)];
    note.numberOfLines = 0; note.font = [UIFont systemFontOfSize:12]; note.textColor = UIColor.grayColor;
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
    [self buildHeader];
    self.navigationItem.rightBarButtonItems = @[
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(add)],
        self.editButtonItem];
}

// 头部：渐变卡 + 小组件预览（照启动器第三图：预览网格在上、列表小图标在下）
- (void)buildHeader {
    CGFloat w = UIScreen.mainScreen.bounds.size.width;
    NSInteger cols = 5;
    NSInteger rows = (NSInteger)ceil(MIN((NSInteger)self.actions.count, 10) / (double)cols);
    CGFloat previewH = rows > 0 ? (26 + rows * 66 + 12) : 0;
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0,0,0,96 + previewH)];
    CAGradientLayer *g = [CAGradientLayer layer];
    g.frame = CGRectMake(16,8,w-32,80);
    g.colors = @[(id)[UIColor colorWithRed:0.35 green:0.35 blue:0.95 alpha:1].CGColor,(id)[UIColor colorWithRed:0.65 green:0.30 blue:0.95 alpha:1].CGColor];
    g.startPoint = CGPointMake(0,0); g.endPoint = CGPointMake(1,1); g.cornerRadius = 20;
    [hdr.layer addSublayer:g];
    UILabel *hl = [[UILabel alloc] initWithFrame:CGRectMake(36,24,300,28)];
    hl.text = @"快捷跳转"; hl.font = [UIFont boldSystemFontOfSize:22]; hl.textColor = UIColor.whiteColor;
    [hdr addSubview:hl];
    UILabel *hs = [[UILabel alloc] initWithFrame:CGRectMake(36,54,320,20)];
    hs.text = @"iOS 27 用「快捷直跳」小组件，点按不闪"; hs.font = [UIFont systemFontOfSize:13]; hs.textColor = [UIColor colorWithWhite:1 alpha:0.85];
    [hdr addSubview:hs];
    if (rows > 0) {
        UILabel *pl = [[UILabel alloc] initWithFrame:CGRectMake(20,100,w-40,20)];
        pl.text = @"小组件预览"; pl.font = [UIFont systemFontOfSize:13]; pl.textColor = UIColor.grayColor;
        [hdr addSubview:pl];
        UIView *card = [[UIView alloc] initWithFrame:CGRectMake(16,124,w-32,rows*66+12)];
        card.backgroundColor = UIColor.whiteColor; card.layer.cornerRadius = 20;
        [hdr addSubview:card];
        CGFloat cellW = (w-32-24) / cols;
        for (NSInteger i = 0; i < MIN((NSInteger)self.actions.count, 10); i++) {
            NSDictionary *a = self.actions[i];
            CGFloat x = 12 + (i % cols) * cellW, y = 10 + (i / cols) * 66;
            UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(x+(cellW-44)/2,y,44,44)];
            iv.image = PinIconImage(a, 44);
            [card addSubview:iv];
            UILabel *nl = [[UILabel alloc] initWithFrame:CGRectMake(x,y+46,cellW,16)];
            nl.text = a[@"name"]; nl.font = [UIFont systemFontOfSize:11];
            nl.textAlignment = NSTextAlignmentCenter; nl.textColor = UIColor.darkGrayColor;
            [card addSubview:nl];
        }
    }
    self.tableView.tableHeaderView = hdr;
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
    return [warn stringByAppendingString:@"不闪直跳（iOS 27）：删掉桌面旧的「快捷跳转」小组件，添加「快捷直跳」，长按它→编辑小组件→选应用，点按直接打开不回本 App。旧「快捷跳转」走 URL 转跳，会闪一下，只适合自定义深链。版本 1.8"];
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
    c.imageView.image = PinIconImage(a, 36);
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
    EditVC *vc = [[EditVC alloc] init];
    vc.action = idx >= 0 ? [self.actions[idx] mutableCopy] : [@{@"name":@"",@"url":@"",@"symbol":@"app.fill",@"color":@"007AFF"} mutableCopy];
    __weak typeof(self) ws = self;
    vc.onSave = ^(NSDictionary *a) {
        NSMutableDictionary *m = [a mutableCopy];
        if (!m[@"id"]) m[@"id"] = [NSUUID UUID].UUIDString;
        if (idx >= 0) ws.actions[idx] = m; else [ws.actions addObject:m];
        SaveActions(ws.actions);
        [ws buildHeader]; [ws.tableView reloadData];
    };
    [self.navigationController pushViewController:vc animated:YES];
}
@end

// 启动图同色（与 UILaunchScreen 的 LaunchColor 一致）：透明窗会被系统渲染成黑，
// 转跳闪的那一下必须是这个浅色，和淘宝等目标 App 的白启动页衔接才不黑。
static UIColor *LaunchColor(void) {
    return [UIColor colorWithRed:0.96 green:0.97 blue:0.99 alpha:1];
}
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
- (void)buildUI {
    if (self.uiBuilt || !self.window) return;
    self.uiBuilt = YES;
    ListVC *vc = [[ListVC alloc] initWithStyle:UITableViewStyleInsetGrouped];
    self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:vc];
}
// v1.8：不再盖遮罩。v1.5-v1.7 退后台盖浅色遮罩+冷启动空白根视图，
// 后台快照全是白空页（用户图1）。快照就该是列表界面：UI 常建、退后台不盖，
// 转跳闪的那一下露列表（旧小组件才走这条；直跳小组件不进主 App）。
- (void)showCover { [self buildUI]; }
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
    if (!target) { [self buildUI]; [self hideCover]; return; }
    self.pendingURL = target;
    self.pendingDate = [NSDate date];
    self.openAttempts = 0;
    [self showCover];
    // 不等 active 立刻发起转跳（等 didBecomeActive 是 v1.4 黑一下停顿的主因）；
    // 太早被系统拒了，didBecomeActive 时再补一次
    [self openPending];
}
- (void)handleDidBecomeActive {
    // pending 超过 3 秒说明是上次转跳的残留（手动打开 App），丢掉不乱跳
    if (self.pendingURL && [self.pendingDate timeIntervalSinceNow] < -3) {
        self.pendingURL = nil;
        [self hideCover];
        return;
    }
    if (self.pendingURL) [self openPending];
    else [self hideCover];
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
        // 打不开才建界面弹窗，不让用户对着空页
        [ws buildUI];
        [ws hideCover];
        UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"打不开" message:[NSString stringWithFormat:@"%@ 没有对应的 App，或 scheme 写错了", u.absoluteString] preferredStyle:UIAlertControllerStyleAlert];
        [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:nil]];
        UIViewController *root = ws.window.rootViewController;
        [root presentViewController:ac animated:YES completion:nil];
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
    ad.window = self.window;
    NSURL *u = options.URLContexts.anyObject.URL;
    if (u) {
        // 冷启动转跳：先建列表界面（后台快照显示列表，不再白屏），再立即转跳
        [ad buildUI];
        [ad handleJumpURL:u];
        [self.window makeKeyAndVisible];
    } else {
        [ad buildUI];
        [self.window makeKeyAndVisible];
    }
}
// 小组件点按热启动：URL 经 scene 通道送达（冷启动走 willConnect 的 URLContexts）
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts {
    NSURL *u = contexts.anyObject.URL;
    if (u) [[self appDelegate] handleJumpURL:u];
}
- (void)sceneWillResignActive:(UIScene *)scene { [[self appDelegate] showCover]; }
- (void)sceneDidBecomeActive:(UIScene *)scene { [[self appDelegate] handleDidBecomeActive]; }
@end
int main(int argc, char *argv[]) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class])); }
}
