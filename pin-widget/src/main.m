#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>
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
static NSUserDefaults *GroupDefaults(void) {
    if (![[NSFileManager defaultManager] containerURLForSecurityApplicationGroupIdentifier:kGroup]) return nil;
    return [[NSUserDefaults alloc] initWithSuiteName:kGroup];
}
static NSMutableArray *LoadActions(void) {
    NSData *d = [GroupDefaults() dataForKey:kKey] ?: [[NSUserDefaults standardUserDefaults] dataForKey:kKey];
    NSArray *raw = nil;
    if (d) {
        id list = [NSJSONSerialization JSONObjectWithData:d options:NSJSONReadingMutableContainers error:nil];
        // v3.4：空数组=用户删空了，以存档为准返回空，不回默认
        if ([list isKindOfClass:[NSArray class]]) raw = list;
    }
    if (!raw) raw = PinDefaults();
    // 统一成可变字典；旧数据无 inWidget 字段 = 已添加到小组件
    NSMutableArray *sel = [NSMutableArray array], *unsel = [NSMutableArray array];
    for (NSDictionary *a in raw) {
        NSMutableDictionary *m = [a mutableCopy];
        if (!m[@"inWidget"]) m[@"inWidget"] = @YES;
        [m[@"inWidget"] boolValue] ? [sel addObject:m] : [unsel addObject:m];
    }
    // 已添加的排在前面（App 内顺序，直跳认图标/排序参考），未添加的在后面
    [sel addObjectsFromArray:unsel];
    return sel;
}
static void SaveActions(NSArray *list) {
    NSData *d = [NSJSONSerialization dataWithJSONObject:list options:0 error:nil];
    NSUserDefaults *g = GroupDefaults();
    [g setObject:d forKey:kKey];
    [g synchronize];
    [[NSUserDefaults standardUserDefaults] setObject:d forKey:kKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
    // v1.9：WidgetCenter 是 Swift-only，ObjC 运行时调不到（旧写法从没生效，
    // 图标靠 15 分钟 timeline 兜底才变）。改调编入主 App 的 Swift helper
    // PinWidgetReloader.reloadAll，保存后小组件实时刷新。
    // App Group 未生效时 widget 读不到这份数据、显示默认动作
    // （界面不红字提醒，v2.5 用户令）。
    Class reloader = NSClassFromString(@"PinWidgetReloader");
    if ([reloader respondsToSelector:@selector(reloadAll)])
        [reloader performSelector:@selector(reloadAll)];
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
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0,0,0,52)];
    hdr.backgroundColor = CNCNCanvas();
    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(16,10,w-32,36)];
    self.statusLabel.numberOfLines = 2;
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
        ws.statusLabel.text = t;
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
    return s == 0 ? (NSInteger)self.actions.count : 1;
}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    return s == 0 ? @"全部动作（绿色 + 添加到小组件，绿色 ✓ 点按移除）" : nil;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    if (s != 1) return nil;
    return @"v3.4 修删空回默认：删完动作小组件不再冒出默认 8 个，空就是空。负一屏 Today 直跳（iOS 17 以下）、桌面 WidgetKit 转跳照旧。版本 3.4";
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    PinCell *c = [t dequeueReusableCellWithIdentifier:@"c"] ?: [[PinCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    c.textLabel.font = [UIFont systemFontOfSize:17]; c.textLabel.textColor = CNCNInk();
    c.detailTextLabel.font = [UIFont systemFontOfSize:12]; c.detailTextLabel.textColor = CNCNSecondary();
    c.indentationWidth = 12; c.indentationLevel = 1;
    if (ip.section == 1) {
        c.textLabel.text = @"添加动作"; c.detailTextLabel.text = nil; c.imageView.image = [UIImage systemImageNamed:@"plus.circle.fill"];
        c.accessoryView = nil; c.accessoryType = UITableViewCellAccessoryNone;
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

// 启动图同色（与 UILaunchScreen 的 LaunchColor 一致）：透明窗会被系统渲染成黑，
// 转跳闪的那一下必须是这个浅色，和淘宝等目标 App 的白启动页衔接才不黑。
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
- (void)buildUI {
    if (self.uiBuilt || !self.window) return;
    self.uiBuilt = YES;
    ListVC *vc = [[ListVC alloc] initWithStyle:UITableViewStylePlain];
    self.window.rootViewController = [[UINavigationController alloc] initWithRootViewController:vc];
}
// v1.8：不再盖遮罩。v1.5-v1.7 退后台盖浅色遮罩+冷启动空白根视图，
// 后台快照全是白空页（用户图1）。快照就该是列表界面：UI 常建、退后台不盖，
// 转跳闪的那一下露列表（URL 小组件点按走这条）。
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
