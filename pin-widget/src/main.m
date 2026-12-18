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
        if ([list isKindOfClass:[NSArray class]] && [list count]) raw = list;
    }
    if (!raw) raw = PinDefaults();
    // 统一成可变字典；旧数据无 inWidget 字段 = 已添加到小组件
    NSMutableArray *sel = [NSMutableArray array], *unsel = [NSMutableArray array];
    for (NSDictionary *a in raw) {
        NSMutableDictionary *m = [a mutableCopy];
        if (!m[@"inWidget"]) m[@"inWidget"] = @YES;
        [m[@"inWidget"] boolValue] ? [sel addObject:m] : [unsel addObject:m];
    }
    // 不变量：已添加的排在前面（顺序=小组件/预览顺序），未添加的在后面
    [sel addObjectsFromArray:unsel];
    return sel;
}
static NSInteger SelectedCount(NSArray *list) {
    NSInteger n = 0;
    for (NSDictionary *a in list) if ([a[@"inWidget"] boolValue]) n++;
    return n;
}
static void SaveActions(NSArray *list) {
    NSData *d = [NSJSONSerialization dataWithJSONObject:list options:0 error:nil];
    NSUserDefaults *g = GroupDefaults();
    [g setObject:d forKey:kKey];
    [g synchronize];
    [[NSUserDefaults standardUserDefaults] setObject:d forKey:kKey];
    // v1.9：WidgetCenter 是 Swift-only，ObjC 运行时调不到（旧写法从没生效，
    // 图标靠 15 分钟 timeline 兜底才变）。改调编入主 App 的 Swift helper
    // PinWidgetReloader.reloadAll，保存后小组件实时刷新。
    // App Group 未生效时 widget 读不到这份数据，刷新了也还是默认动作，
    // 界面页脚/状态行明示，须带 App Group 证书签装。
    Class reloader = NSClassFromString(@"PinWidgetReloader");
    if ([reloader respondsToSelector:@selector(reloadAll)])
        [reloader performSelector:@selector(reloadAll)];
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

// 预览格子：图标+名称，编辑状态右上角红 X 移除
@interface PreviewCell : UICollectionViewCell
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UIButton *xButton;
@property (nonatomic, copy) void (^onRemove)(void);
@end
@implementation PreviewCell
- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        self.iconView = [[UIImageView alloc] initWithFrame:CGRectMake((f.size.width-44)/2,2,44,44)];
        [self.contentView addSubview:self.iconView];
        self.nameLabel = [[UILabel alloc] initWithFrame:CGRectMake(0,48,f.size.width,16)];
        self.nameLabel.font = CNRounded(11, UIFontWeightBold);
        self.nameLabel.textAlignment = NSTextAlignmentCenter;
        self.nameLabel.textColor = CNCNSecondary();
        [self.contentView addSubview:self.nameLabel];
        self.xButton = [UIButton buttonWithType:UIButtonTypeCustom];
        self.xButton.frame = CGRectMake((f.size.width-44)/2+44-12,0,24,24); // 框内，旧 -4 出界点按/复用易出问题
        self.xButton.backgroundColor = CNCNAccent(); // 番茄只给你的动作：移除
        self.xButton.layer.cornerRadius = 12;
        self.xButton.layer.borderWidth = 1.5;
        self.xButton.layer.borderColor = CNCNSurface().CGColor;
        [self.xButton setTitle:@"×" forState:UIControlStateNormal];
        self.xButton.titleLabel.font = [UIFont boldSystemFontOfSize:13];
        self.xButton.hidden = YES;
        [self.xButton addTarget:self action:@selector(xTap) forControlEvents:UIControlEventTouchUpInside];
        [self.contentView addSubview:self.xButton];
    }
    return self;
}
- (void)xTap { if (self.onRemove) self.onRemove(); }
- (void)prepareForReuse { [super prepareForReuse]; self.onRemove = nil; self.iconView.image = nil; self.xButton.hidden = YES; }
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
        self.card.backgroundColor = CNCNSurface();
        self.card.layer.cornerRadius = 20;
        self.card.layer.cornerCurve = kCACornerCurveContinuous;
        self.card.layer.shadowColor = [UIColor blackColor].CGColor;
        self.card.layer.shadowOpacity = 0.05; self.card.layer.shadowRadius = 10;
        self.card.layer.shadowOffset = CGSizeMake(0,3);
        self.backgroundView = [[UIView alloc] init];
        [self.backgroundView addSubview:self.card];
        self.selectedBackgroundView = [[UIView alloc] init];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.card.frame = CGRectInset(self.bounds, 16, 4);
    self.contentView.frame = CGRectInset(self.bounds, 16, 4);
    if (self.accessoryView) {
        CGRect af = self.accessoryView.frame;
        af.origin.x = self.bounds.size.width - 16 - af.size.width - 8;
        af.origin.y = (self.bounds.size.height - af.size.height) / 2;
        self.accessoryView.frame = af;
    }
}
@end

@interface ListVC : UITableViewController <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) NSMutableArray *actions;
@property (nonatomic, strong) UICollectionView *previewView;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *doneButton;
@property (nonatomic, assign) BOOL previewEditing;
@property (nonatomic, assign) BOOL previewMoving;
@property (nonatomic, assign) BOOL previewOrderDirty;
@property (nonatomic, strong) UIView *dock;
@end
@implementation ListVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"快捷跳转";
    self.actions = LoadActions();
    self.tableView.rowHeight = 68;
    self.tableView.backgroundColor = CNCNCanvas();
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone; // 无发丝线，雾灰/白分离
    self.tableView.contentInset = UIEdgeInsetsMake(0,0,120,0); // dock 下留白（DESIGN §5）
    UINavigationBarAppearance *nav = [[UINavigationBarAppearance alloc] init];
    [nav configureWithTransparentBackground];
    nav.titleTextAttributes = @{NSFontAttributeName: CNFontCardTitle(), NSForegroundColorAttributeName: CNCNInk()};
    self.navigationController.navigationBar.standardAppearance = nav;
    self.navigationController.navigationBar.scrollEdgeAppearance = nav;
    self.navigationController.navigationBar.tintColor = CNCNInk();
    [self buildHeader];
    [self buildDock];
    self.navigationItem.rightBarButtonItems = @[
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(add)],
        self.editButtonItem];
}

// 头部：渐变卡 + 状态行 + 小组件预览（照启动器：预览在上、列表在下）。
// v1.9 预览可编辑：长按预览图标进编辑（右上角 X 移除、拖动实时排序），
// 下方列表点绿色 + 添加到预览；每次增删排序都 SaveActions 实时刷小组件。
// 头部（Corner Nook，DESIGN.md）：墨色 hero 卡（圆角34）左下咬口嵌白胶囊，
// 状态行 + 白面预览卡（圆角30，无边框无阴影）。番茄只给直跳点/移除/添加盘点。
- (void)buildHeader {
    CGFloat w = UIScreen.mainScreen.bounds.size.width;
    NSInteger cols = 5;
    NSInteger sel = SelectedCount(self.actions);
    NSInteger rows = MAX(1, (NSInteger)ceil(sel / (double)cols));
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0,0,0,176)];
    hdr.backgroundColor = CNCNCanvas();
    // v2.2 全新现代风：靛紫→青渐变大卡 + 光晕圆 + 大字，抛弃旧黑 hero/番茄
    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(16,8,w-32,132)];
    hero.layer.cornerRadius = 28; hero.layer.cornerCurve = kCACornerCurveContinuous; hero.clipsToBounds = YES;
    CAGradientLayer *grad = [CAGradientLayer layer];
    grad.frame = hero.bounds; grad.startPoint = CGPointMake(0,0); grad.endPoint = CGPointMake(1,1);
    grad.colors = @[(id)[UIColor colorWithRed:0.36 green:0.24 blue:0.95 alpha:1].CGColor,
                    (id)[UIColor colorWithRed:0.10 green:0.45 blue:1.0 alpha:1].CGColor,
                    (id)[UIColor colorWithRed:0.0 green:0.85 blue:0.80 alpha:1].CGColor];
    [hero.layer addSublayer:grad];
    for (NSArray *c in @[@[@(w-150),@(-50),@(130),@(0.20)], @[@(w-90),@(70),@(90),@(0.14)], @[@(-30),@(80),@(100),@(0.12)]]) {
        UIView *orb = [[UIView alloc] initWithFrame:CGRectMake([c[0] floatValue],[c[1] floatValue],[c[2] floatValue],[c[2] floatValue])];
        orb.backgroundColor = [UIColor colorWithWhite:1 alpha:[c[3] floatValue]];
        orb.layer.cornerRadius = [c[2] floatValue]/2; [hero addSubview:orb];
    }
    [hdr addSubview:hero];
    UILabel *eyebrow = [[UILabel alloc] initWithFrame:CGRectMake(20,16,w-120,18)];
    eyebrow.text = @"⚡ iOS 27 DIRECT JUMP"; eyebrow.font = CNRounded(12, UIFontWeightHeavy);
    eyebrow.textColor = [UIColor colorWithWhite:1 alpha:0.75]; [hero addSubview:eyebrow];
    UILabel *hl = [[UILabel alloc] initWithFrame:CGRectMake(20,36,240,44)];
    hl.text = @"快捷跳转"; hl.font = CNRounded(36, UIFontWeightHeavy); hl.textColor = UIColor.whiteColor;
    [hero addSubview:hl];
    UILabel *hs = [[UILabel alloc] initWithFrame:CGRectMake(20,86,w-72,36)];
    hs.numberOfLines = 2; hs.text = @"点按直达，不回主 App\n长按桌面添加「快捷直跳」编辑选应用";
    hs.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    hs.textColor = [UIColor colorWithWhite:1 alpha:0.85]; [hero addSubview:hs];
    UILabel *chipL = [[UILabel alloc] initWithFrame:CGRectMake(w-32-58,16,44,22)];
    chipL.text = @"v2.2"; chipL.font = CNFontChip(); chipL.textAlignment = NSTextAlignmentCenter;
    chipL.textColor = UIColor.whiteColor; chipL.backgroundColor = [UIColor colorWithWhite:1 alpha:0.22];
    chipL.layer.cornerRadius = 11; chipL.clipsToBounds = YES; [hero addSubview:chipL];
    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(20,148,w-40,36)];
    self.statusLabel.numberOfLines = 2;
    self.statusLabel.font = CNFontMeta();
    self.statusLabel.textColor = GroupDefaults() ? CNCNSecondary() : CNCNAccent();
    self.statusLabel.text = GroupDefaults() ? @"正在查桌面小组件…" : @"⚠ App Group 未生效：小组件图标不会实时同步。v2.2 已把权限签进包内，签名时保留 entitlements 再签";
    [hdr addSubview:self.statusLabel];
    CGFloat py = 188;
    UILabel *pl = [[UILabel alloc] initWithFrame:CGRectMake(20,py,w-120,22)];
    pl.text = @"小组件预览"; pl.font = CNFontCardTitle(); pl.textColor = CNCNInk();
    [hdr addSubview:pl];
    UILabel *ps = [[UILabel alloc] initWithFrame:CGRectMake(20,py+22,w-120,16)];
    ps.text = @"长按编辑：拖动排序，× 移除"; ps.font = CNFontMeta(); ps.textColor = CNCNSecondary();
    [hdr addSubview:ps];
    self.doneButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.doneButton.frame = CGRectMake(w-80,py,64,32);
    [self.doneButton setTitle:@"完成" forState:UIControlStateNormal];
    self.doneButton.titleLabel.font = CNFontPillName();
    self.doneButton.tintColor = CNCNAccent();
    self.doneButton.hidden = !self.previewEditing;
    [self.doneButton addTarget:self action:@selector(endPreviewEdit) forControlEvents:UIControlEventTouchUpInside];
    [hdr addSubview:self.doneButton];
    UIView *card = CNCard(CGRectMake(16,py+44,w-32,rows*66+16), 24);
    [hdr addSubview:card];
    if (sel == 0) {
        UILabel *empty = [[UILabel alloc] initWithFrame:card.bounds];
        empty.text = @"还没添加，点下方列表的 + 添加到小组件";
        empty.font = CNFontBody(); empty.textColor = CNCNSecondary();
        empty.textAlignment = NSTextAlignmentCenter;
        [card addSubview:empty];
        self.previewView = nil;
    } else {
        UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
        CGFloat cellW = (w-32-24) / cols;
        layout.itemSize = CGSizeMake(cellW, 66);
        layout.minimumInteritemSpacing = 0;
        layout.minimumLineSpacing = 0;
        layout.sectionInset = UIEdgeInsetsMake(8,12,8,12);
        self.previewView = [[UICollectionView alloc] initWithFrame:card.bounds collectionViewLayout:layout];
        self.previewView.backgroundColor = UIColor.clearColor;
        self.previewView.dataSource = self;
        self.previewView.delegate = self;
        self.previewView.scrollEnabled = NO;
        [self.previewView registerClass:[PreviewCell class] forCellWithReuseIdentifier:@"p"];
        UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(previewLongPress:)];
        lp.minimumPressDuration = 0.35;
        [self.previewView addGestureRecognizer:lp];
        [card addSubview:self.previewView];
    }
    hdr.frame = CGRectMake(0,0,0,py+44+rows*66+16+CNSectionGap);
    self.tableView.tableHeaderView = hdr;
    [self refreshWidgetStatus];
}
// 分离悬浮 dock（DESIGN §4）：白玻璃胶囊（预览/动作计数）+ 独立 64pt 墨盘添加钮带番茄点。
// 唯一带阴影的系统元素（ink 10% / r22 / y10）。液态玻璃：26+ 真玻璃，以下 ultraThin。
- (void)buildDock {
    [self.dock removeFromSuperview];
    CGFloat w = self.view.bounds.size.width, h = self.view.bounds.size.height;
    UIView *dock = [[UIView alloc] initWithFrame:CGRectMake(16,h-104,w-32,CNDockHeight)];
    dock.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleWidth;
    UIVisualEffectView *capsule = CNGlass(CGRectMake(0,0,w-32-CNDockHeight-10,CNDockHeight), CNDockHeight/2, NO);
    capsule.layer.shadowColor = CNCNInk().CGColor;
    capsule.layer.shadowOpacity = 0.10; capsule.layer.shadowRadius = 22;
    capsule.layer.shadowOffset = CGSizeMake(0,10);
    UILabel *dl = [[UILabel alloc] initWithFrame:CGRectMake(20,10,capsule.bounds.size.width-40,20)];
    dl.text = [NSString stringWithFormat:@"已添加 %ld 个", (long)SelectedCount(self.actions)];
    dl.font = CNFontPillName(); dl.textColor = CNCNInk();
    [capsule.contentView addSubview:dl];
    UILabel *ds = [[UILabel alloc] initWithFrame:CGRectMake(20,32,capsule.bounds.size.width-40,16)];
    ds.text = @"桌面用「快捷直跳」不闪"; ds.font = CNFontMeta(); ds.textColor = CNCNSecondary();
    [capsule.contentView addSubview:ds];
    [dock addSubview:capsule];
    UIButton *addDisc = [UIButton buttonWithType:UIButtonTypeCustom];
    addDisc.frame = CGRectMake(w-32-CNDockHeight,0,CNDockHeight,CNDockHeight);
    addDisc.backgroundColor = CNCNInk();
    addDisc.layer.cornerRadius = CNDockHeight/2;
    addDisc.layer.cornerCurve = kCACornerCurveContinuous;
    addDisc.layer.shadowColor = CNCNInk().CGColor;
    addDisc.layer.shadowOpacity = 0.10; addDisc.layer.shadowRadius = 22;
    addDisc.layer.shadowOffset = CGSizeMake(0,10);
    [addDisc setImage:[UIImage systemImageNamed:@"plus" withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:22 weight:UIImageSymbolWeightBold]] forState:UIControlStateNormal];
    addDisc.tintColor = CNCNCanvas();
    [addDisc addTarget:self action:@selector(add) forControlEvents:UIControlEventTouchUpInside];
    UIView *tdot = [[UIView alloc] initWithFrame:CGRectMake(CNDockHeight-18,6,14,14)];
    tdot.backgroundColor = CNCNAccent(); tdot.layer.cornerRadius = 7;
    tdot.layer.borderWidth = 2; tdot.layer.borderColor = CNCNCanvas().CGColor;
    tdot.userInteractionEnabled = NO;
    [addDisc addSubview:tdot];
    [dock addSubview:addDisc];
    [self.view addSubview:dock];
    self.dock = dock;
}
// 查桌面小组件种类，状态行明示：还回主 App 多半是桌面仍是旧 URL 小组件
- (void)refreshWidgetStatus {
    if (!GroupDefaults()) return; // 红字警告已占状态行
    Class reloader = NSClassFromString(@"PinWidgetReloader");
    if (![reloader respondsToSelector:@selector(currentKinds:)]) return;
    __weak typeof(self) ws = self;
    void (^cb)(NSArray *) = ^(NSArray *kinds) {
        BOOL direct = [kinds containsObject:@"PinWidgetDirect"];
        BOOL old = [kinds containsObject:@"PinWidget"];
        NSString *t;
        if (direct && old) t = @"桌面两个小组件都在：点「快捷直跳」不闪，旧的会回本 App，建议删掉旧的";
        else if (direct) t = @"✓ 桌面是「快捷直跳」，点按直接打开不回本 App";
        else if (old) t = @"⚠ 桌面还是旧 URL 小组件，所以点按先回本 App 再跳。长按桌面删掉它，添加「快捷直跳」再长按编辑选应用";
        else t = @"桌面还没添加小组件：长按桌面 → 添加「快捷直跳」（不闪）";
        ws.statusLabel.text = t;
        ws.statusLabel.textColor = (old && !direct) ? CNCNAccent() : CNCNSecondary();
    };
    // 签后自检：appex/元数据被签名工具丢弃时当场明示（直跳编辑页崩的常见因）
    NSString *appex = [[NSBundle mainBundle].bundlePath stringByAppendingPathComponent:@"PlugIns/PinWidgetExtension.appex"];
    BOOL appexOK = [[NSFileManager defaultManager] fileExistsAtPath:appex];
    BOOL metaOK = [[NSFileManager defaultManager] fileExistsAtPath:[appex stringByAppendingPathComponent:@"Metadata.appintents/extract.actionsdata"]];
    if (!appexOK || !metaOK) {
        self.statusLabel.text = @"⚠ 签名把小组件扩展或其元数据弄丢了：换签名工具重签，保留 PlugIns 里的扩展";
        self.statusLabel.textColor = CNCNAccent();
        return;
    }
    [reloader performSelector:@selector(currentKinds:) withObject:cb];
}
- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshWidgetStatus];
}
- (void)endPreviewEdit {
    self.previewEditing = NO;
    self.doneButton.hidden = YES;
    for (PreviewCell *c in self.previewView.visibleCells) c.xButton.hidden = YES;
}
// v2.0 长按闪退修复：v1.9 在 Began 里先 reloadData 再同帧 beginInteractiveMovement，
// reload 把 cell 全部作废、layout 还没重建就开始交互拖动，iOS 27 直接 trap。
// 改法：不 reload，只把可见 cell 的 × 显示出来；layoutIfNeeded 后再 begin 并查返回值；
// 拖动中 moveItem 不 reload 表格（旧写法拖动中刷表头集合视图同样危险），松手再刷。
- (void)previewLongPress:(UILongPressGestureRecognizer *)gr {
    if (!self.previewView) return;
    NSIndexPath *ip = [self.previewView indexPathForItemAtPoint:[gr locationInView:self.previewView]];
    switch (gr.state) {
        case UIGestureRecognizerStateBegan: {
            if (!ip || ip.item >= SelectedCount(self.actions)) return;
            self.previewEditing = YES;
            self.doneButton.hidden = NO;
            for (PreviewCell *c in self.previewView.visibleCells) c.xButton.hidden = NO;
            [self.previewView layoutIfNeeded];
            self.previewMoving = [self.previewView beginInteractiveMovementForItemAtIndexPath:ip];
            break;
        }
        case UIGestureRecognizerStateChanged:
            if (self.previewMoving)
                [self.previewView updateInteractiveMovementTargetPosition:[gr locationInView:self.previewView]];
            break;
        case UIGestureRecognizerStateEnded:
            if (self.previewMoving) [self.previewView endInteractiveMovement];
            self.previewMoving = NO;
            if (self.previewOrderDirty) { self.previewOrderDirty = NO; [self.tableView reloadData]; [self buildDock]; }
            break;
        default:
            if (self.previewMoving) [self.previewView cancelInteractiveMovement];
            self.previewMoving = NO;
            break;
    }
}
- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)s {
    return SelectedCount(self.actions);
}
- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    PreviewCell *c = [cv dequeueReusableCellWithReuseIdentifier:@"p" forIndexPath:ip];
    if (ip.item >= (NSInteger)self.actions.count) return c; // 防 reload 竞态越界
    NSDictionary *a = self.actions[ip.item]; // 已添加排在前面，预览序=数组序
    c.iconView.image = PinIconImage(a, 44);
    c.nameLabel.text = a[@"name"];
    c.xButton.hidden = !self.previewEditing;
    __weak typeof(self) ws = self;
    NSInteger idx = ip.item;
    c.onRemove = ^{ [ws removeFromWidgetAtIndex:idx]; };
    return c;
}
- (BOOL)collectionView:(UICollectionView *)cv canMoveItemAtIndexPath:(NSIndexPath *)ip { return ip.item < SelectedCount(self.actions); }
- (void)collectionView:(UICollectionView *)cv moveItemAtIndexPath:(NSIndexPath *)from toIndexPath:(NSIndexPath *)to {
    id a = self.actions[from.item];
    [self.actions removeObjectAtIndex:from.item];
    [self.actions insertObject:a atIndex:to.item];
    SaveActions(self.actions); // 拖动排序实时同步小组件；表格松手再刷（见 previewLongPress）
    self.previewOrderDirty = YES;
}
- (void)removeFromWidgetAtIndex:(NSInteger)idx {
    NSInteger sel = SelectedCount(self.actions);
    if (idx < 0 || idx >= sel) return;
    NSMutableDictionary *a = self.actions[idx];
    a[@"inWidget"] = @NO;
    [self.actions removeObjectAtIndex:idx];
    [self.actions insertObject:a atIndex:sel - 1]; // 落到未添加区第一个
    SaveActions(self.actions);
    [self buildHeader];
    [self buildDock];
    [self.tableView reloadData];
}
- (void)addToWidget:(UIButton *)b {
    NSInteger idx = b.tag;
    if (idx < 0 || idx >= (NSInteger)self.actions.count) return;
    NSMutableDictionary *a = self.actions[idx];
    if ([a[@"inWidget"] boolValue]) return;
    NSInteger sel = SelectedCount(self.actions);
    a[@"inWidget"] = @YES;
    [self.actions removeObjectAtIndex:idx];
    [self.actions insertObject:a atIndex:sel]; // 追加到预览末尾
    SaveActions(self.actions);
    [self buildHeader];
    [self buildDock];
    [self.tableView reloadData];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)t { return 2; }
- (NSInteger)tableView:(UITableView *)t numberOfRowsInSection:(NSInteger)s {
    return s == 0 ? (NSInteger)self.actions.count : 1;
}
- (NSString *)tableView:(UITableView *)t titleForHeaderInSection:(NSInteger)s {
    return s == 0 ? @"全部动作（点 + 添加到上方小组件，点行测试跳转，ⓘ 编辑）" : nil;
}
- (NSString *)tableView:(UITableView *)t titleForFooterInSection:(NSInteger)s {
    if (s != 1) return nil;
    NSString *warn = GroupDefaults() ? @"" : @"App Group 未生效，小组件只能显示默认动作。v2.2 已把 group.com.donk.pinwidget 签进 App 与小组件，签名工具须保留 entitlements（不要清空权限）再签。\n";
    return [warn stringByAppendingString:@"不闪直跳（iOS 27）：删掉桌面旧的「快捷跳转」小组件，添加「快捷直跳」，长按它→编辑小组件→选应用，点按直接打开不回本 App。旧「快捷跳转」走 URL 转跳，会闪一下，只适合自定义深链和自定义图标；点小组件空白处回本 App 是系统默认，点中图标才直跳。版本 2.2"];
}
- (UITableViewCell *)tableView:(UITableView *)t cellForRowAtIndexPath:(NSIndexPath *)ip {
    PinCell *c = [t dequeueReusableCellWithIdentifier:@"c"] ?: [[PinCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    c.textLabel.font = CNFontPillName(); c.textLabel.textColor = CNCNInk();
    c.detailTextLabel.font = CNFontMeta(); c.detailTextLabel.textColor = CNCNSecondary();
    c.indentationWidth = 12; c.indentationLevel = 1;
    if (ip.section == 1) {
        c.textLabel.text = @"添加动作"; c.detailTextLabel.text = nil; c.imageView.image = [UIImage systemImageNamed:@"plus.circle.fill"];
        c.accessoryView = nil; c.accessoryType = UITableViewCellAccessoryNone;
        return c;
    }
    NSDictionary *a = self.actions[ip.row];
    c.textLabel.text = a[@"name"];
    c.detailTextLabel.text = a[@"url"];
    c.imageView.image = PinIconImage(a, 36);
    // 右侧：+ 添加到小组件（已添加显示 ✓）+ ⓘ 编辑
    UIView *acc = [[UIView alloc] initWithFrame:CGRectMake(0,0,76,36)];
    UIButton *addB = [UIButton buttonWithType:UIButtonTypeSystem];
    addB.frame = CGRectMake(0,3,36,30);
    BOOL inW = [a[@"inWidget"] boolValue];
    [addB setImage:[UIImage systemImageNamed:inW ? @"checkmark.circle.fill" : @"plus.circle.fill"] forState:UIControlStateNormal];
    addB.tintColor = inW ? CNCNTertiary() : CNCNAccent();
    addB.tag = ip.row;
    [addB addTarget:self action:@selector(addToWidget:) forControlEvents:UIControlEventTouchUpInside];
    [acc addSubview:addB];
    UIButton *infoB = [UIButton buttonWithType:UIButtonTypeSystem];
    infoB.frame = CGRectMake(40,3,36,30);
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
- (BOOL)tableView:(UITableView *)t canMoveRowAtIndexPath:(NSIndexPath *)ip { return NO; } // 排序在上方预览拖动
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
        else [ws.actions insertObject:m atIndex:SelectedCount(ws.actions)]; // 新动作直接进小组件预览末尾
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
