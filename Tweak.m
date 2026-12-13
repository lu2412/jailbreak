#ifndef APELIN_PACKAGE_ID
#define APELIN_PACKAGE_ID "local.apelin.appstorefloatingbar"
#endif
#ifndef APELIN_BUILD_ID
#define APELIN_BUILD_ID "user"
#endif
// SPDX-License-Identifier: MIT
// Copyright (c) 2026 OwnGoal Studio
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <os/log.h>
#import <substrate.h>

static os_log_t FloatingBarLog(void) {
    static os_log_t log;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        log = os_log_create(APELIN_PACKAGE_ID, "tweak");
    });
    return log;
}

static void (*OriginalViewDidAppear)(UIViewController *, SEL, BOOL);
@class ASFBWindowGestureDelegate;
static Class LastRootClass;
static Class LastTabClass;
static __weak UITabBarController *ActiveTabs;
@class ASFBFloatingBar;
static __weak UIView *ActiveCapsule;
static __weak UIWindow *ActiveGestureWindow;
static ASFBFloatingBar *ActiveGestureTarget;
static __weak UIGestureRecognizer *ActiveWindowGesture;
static ASFBWindowGestureDelegate *ActiveGestureDelegate;

static NSString * const ASFBSettingsChangedNotification = @"local.apelin.appstorefloatingbar/changed";
static BOOL ASFBEnabled = YES;
static BOOL ASFBSearchOnLeft = YES;
static CGFloat ASFBBarWidth = 300.0;
static CGFloat ASFBGlassAlpha = 0.24;
static CGFloat ASFBLensAlpha = 0.22;
static CGFloat ASFBSelectionAlpha = 0.24;
static BOOL ASFBFrostedWhite = NO;

static void ASFBLoadSettings(void) {
    NSNumber *enabled = (__bridge NSNumber *)CFPreferencesCopyAppValue(CFSTR("enabled"), CFSTR(APELIN_PACKAGE_ID));
    NSNumber *searchOnLeft = (__bridge NSNumber *)CFPreferencesCopyAppValue(CFSTR("searchOnLeft"), CFSTR(APELIN_PACKAGE_ID));
    NSNumber *barWidth = (__bridge NSNumber *)CFPreferencesCopyAppValue(CFSTR("barWidth"), CFSTR(APELIN_PACKAGE_ID));
    NSNumber *glassAlpha = (__bridge NSNumber *)CFPreferencesCopyAppValue(CFSTR("glassAlpha"), CFSTR(APELIN_PACKAGE_ID));
    NSNumber *lensAlpha = (__bridge NSNumber *)CFPreferencesCopyAppValue(CFSTR("lensAlpha"), CFSTR(APELIN_PACKAGE_ID));
    NSNumber *selectionAlpha = (__bridge NSNumber *)CFPreferencesCopyAppValue(CFSTR("selectionAlpha"), CFSTR(APELIN_PACKAGE_ID));
    NSNumber *frostedWhite = (__bridge NSNumber *)CFPreferencesCopyAppValue(CFSTR("frostedWhite"), CFSTR(APELIN_PACKAGE_ID));
    if (enabled != nil) ASFBEnabled = enabled.boolValue;
    if (searchOnLeft != nil) ASFBSearchOnLeft = searchOnLeft.boolValue;
    if (barWidth != nil) ASFBBarWidth = MAX(240.0, MIN(380.0, barWidth.doubleValue));
    if (glassAlpha != nil) ASFBGlassAlpha = MAX(0.08, MIN(0.55, glassAlpha.doubleValue));
    if (lensAlpha != nil) ASFBLensAlpha = MAX(0.04, MIN(0.48, lensAlpha.doubleValue));
    if (selectionAlpha != nil) ASFBSelectionAlpha = MAX(0.08, MIN(0.50, selectionAlpha.doubleValue));
    if (frostedWhite != nil) ASFBFrostedWhite = frostedWhite.boolValue;
    if (enabled != nil) CFRelease((CFTypeRef)enabled);
    if (searchOnLeft != nil) CFRelease((CFTypeRef)searchOnLeft);
    if (barWidth != nil) CFRelease((CFTypeRef)barWidth);
    if (glassAlpha != nil) CFRelease((CFTypeRef)glassAlpha);
    if (lensAlpha != nil) CFRelease((CFTypeRef)lensAlpha);
    if (selectionAlpha != nil) CFRelease((CFTypeRef)selectionAlpha);
    if (frostedWhite != nil) CFRelease((CFTypeRef)frostedWhite);
}

static void ASFBSaveSettings(void) {
    CFPreferencesSetAppValue(CFSTR("enabled"), (__bridge CFPropertyListRef)@(ASFBEnabled), CFSTR(APELIN_PACKAGE_ID));
    CFPreferencesSetAppValue(CFSTR("searchOnLeft"), (__bridge CFPropertyListRef)@(ASFBSearchOnLeft), CFSTR(APELIN_PACKAGE_ID));
    CFPreferencesSetAppValue(CFSTR("barWidth"), (__bridge CFPropertyListRef)@(ASFBBarWidth), CFSTR(APELIN_PACKAGE_ID));
    CFPreferencesSetAppValue(CFSTR("glassAlpha"), (__bridge CFPropertyListRef)@(ASFBGlassAlpha), CFSTR(APELIN_PACKAGE_ID));
    CFPreferencesSetAppValue(CFSTR("lensAlpha"), (__bridge CFPropertyListRef)@(ASFBLensAlpha), CFSTR(APELIN_PACKAGE_ID));
    CFPreferencesSetAppValue(CFSTR("selectionAlpha"), (__bridge CFPropertyListRef)@(ASFBSelectionAlpha), CFSTR(APELIN_PACKAGE_ID));
    CFPreferencesSetAppValue(CFSTR("frostedWhite"), (__bridge CFPropertyListRef)@(ASFBFrostedWhite), CFSTR(APELIN_PACKAGE_ID));
    CFPreferencesAppSynchronize(CFSTR(APELIN_PACKAGE_ID));
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                          (__bridge CFStringRef)ASFBSettingsChangedNotification, NULL, NULL, true);
}

@class ASFBFloatingBar;
@class ASFBWindowGestureDelegate;
static void ASFBApplySettings(void);
static ASFBFloatingBar *InstallCapsule(UITabBarController *tabs, UIWindow *window);
static void ASFBInstallWindowGesture(UIWindow *window, ASFBFloatingBar *target);
static void ASFBRemoveWindowGesture(void);

@interface ASFBWindowGestureDelegate : NSObject <UIGestureRecognizerDelegate>
@end

@interface ASFBFloatingBar : UIView
@property(nonatomic, weak) UITabBarController *tabs;
@property(nonatomic, strong) NSArray<UIButton *> *buttons;
@property(nonatomic, strong) UIButton *searchButton;
@property(nonatomic, strong) UIVisualEffectView *glassView;
@property(nonatomic, strong) UIView *lensView;
@property(nonatomic, strong) UIView *selectionView;
@property(nonatomic, strong) NSLayoutConstraint *glassLeadingConstraint;
@property(nonatomic, strong) NSLayoutConstraint *glassTrailingConstraint;
- (instancetype)initWithTabs:(UITabBarController *)tabs;
- (void)refresh;
- (void)layoutSubviews;
- (void)showSettings:(UILongPressGestureRecognizer *)gesture;
- (void)applySettings;
@end

@implementation ASFBFloatingBar

- (void)applySettings {
    self.glassView.effect = [UIBlurEffect effectWithStyle:ASFBFrostedWhite ? UIBlurEffectStyleExtraLight : UIBlurEffectStyleSystemMaterialLight];
    self.glassView.alpha = ASFBFrostedWhite ? (0.88 + ASFBGlassAlpha * 0.20) : (0.78 + ASFBGlassAlpha * 0.55);
    self.lensView.backgroundColor = [UIColor colorWithRed:0.80 green:0.88 blue:1.0 alpha:ASFBLensAlpha];
    self.selectionView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:ASFBFrostedWhite ? MIN(0.70, ASFBSelectionAlpha + 0.14) : ASFBSelectionAlpha];
    [self rebuild];
}

- (void)showSettings:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateBegan || self.tabs == nil || self.tabs.presentedViewController != nil) {
        return;
    }
    UIViewController *panel = [[UIViewController alloc] init];
    panel.modalPresentationStyle = UIModalPresentationOverCurrentContext;
    panel.modalTransitionStyle = UIModalTransitionStyleCrossDissolve;
    panel.view.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.12];

    UIBlurEffectStyle panelBlurStyle = ASFBFrostedWhite ? UIBlurEffectStyleExtraLight : UIBlurEffectStyleSystemMaterialLight;
    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:panelBlurStyle]];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:ASFBFrostedWhite ? 0.76 : 0.58];
    card.layer.cornerRadius = 24.0;
    card.layer.masksToBounds = YES;
    card.layer.borderWidth = 1.0;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.72].CGColor;
    [panel.view addSubview:card];
    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:panel.view.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:panel.view.centerYAnchor],
        [card.leadingAnchor constraintGreaterThanOrEqualToAnchor:panel.view.leadingAnchor constant:20.0],
        [card.trailingAnchor constraintLessThanOrEqualToAnchor:panel.view.trailingAnchor constant:-20.0],
        [card.widthAnchor constraintLessThanOrEqualToConstant:360.0]
    ]];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 10.0;
    stack.layoutMargins = UIEdgeInsetsMake(18.0, 18.0, 16.0, 18.0);
    stack.layoutMarginsRelativeArrangement = YES;
    [card.contentView addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:card.contentView.topAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:card.contentView.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:card.contentView.trailingAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:card.contentView.bottomAnchor]
    ]];

    UILabel *title = [[UILabel alloc] init];
    title.text = @"悬浮底栏";
    title.font = [UIFont systemFontOfSize:23.0 weight:UIFontWeightSemibold];
    title.textColor = UIColor.labelColor;
    [stack addArrangedSubview:title];

    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.text = @"双指长按打开设置 · 修改后立即生效";
    subtitle.font = [UIFont systemFontOfSize:13.0];
    subtitle.textColor = UIColor.secondaryLabelColor;
    [stack addArrangedSubview:subtitle];

    __weak ASFBFloatingBar *weakSelf = self;
    void (^saveAndApply)(void) = ^{
        ASFBSaveSettings();
        [weakSelf applySettings];
        ASFBApplySettings();
    };
    void (^addAccordion)(NSString *, UIView *, BOOL) = ^(NSString *name, UIView *content, BOOL expanded) {
        UIButton *header = [UIButton buttonWithType:UIButtonTypeSystem];
        header.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        header.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightSemibold];
        UIButtonConfiguration *headerConfiguration = [UIButtonConfiguration plainButtonConfiguration];
        headerConfiguration.contentInsets = NSDirectionalEdgeInsetsMake(11.0, 14.0, 11.0, 14.0);
        header.configuration = headerConfiguration;
        header.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.58];
        header.layer.cornerRadius = 15.0;
        header.layer.borderWidth = 1.0;
        header.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.64].CGColor;
        [header setTitle:[NSString stringWithFormat:@"%@    %@", expanded ? @"⌃" : @"⌄", name] forState:UIControlStateNormal];
        header.accessibilityLabel = name;
        [stack addArrangedSubview:header];
        content.layer.cornerRadius = 15.0;
        content.layer.masksToBounds = YES;
        content.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.30];
        content.layoutMargins = UIEdgeInsetsMake(12.0, 14.0, 12.0, 14.0);
        if ([content isKindOfClass:[UIStackView class]]) {
            ((UIStackView *)content).layoutMarginsRelativeArrangement = YES;
        }
        content.hidden = !expanded;
        [stack addArrangedSubview:content];
        [header addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
            content.hidden = !content.hidden;
            [header setTitle:[NSString stringWithFormat:@"%@    %@", content.hidden ? @"⌄" : @"⌃", name] forState:UIControlStateNormal];
            [UIView animateWithDuration:0.22 animations:^{ [panel.view layoutIfNeeded]; }];
        }] forControlEvents:UIControlEventTouchUpInside];
    };

    UISwitch *enabled = [[UISwitch alloc] init];
    enabled.on = ASFBEnabled;
    UILabel *enabledLabel = [[UILabel alloc] init];
    enabledLabel.text = @"显示悬浮底栏";
    enabledLabel.textColor = UIColor.labelColor;
    UIStackView *displayContent = [[UIStackView alloc] initWithArrangedSubviews:@[enabledLabel, enabled]];
    displayContent.axis = UILayoutConstraintAxisHorizontal;
    displayContent.distribution = UIStackViewDistributionFill;
    [enabled addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
        ASFBEnabled = enabled.isOn;
        saveAndApply();
    }] forControlEvents:UIControlEventValueChanged];

    UISegmentedControl *position = [[UISegmentedControl alloc] initWithItems:@[@"左侧", @"右侧"]];
    position.selectedSegmentIndex = ASFBSearchOnLeft ? 0 : 1;
    UILabel *positionLabel = [[UILabel alloc] init];
    positionLabel.text = @"搜索按钮位置";
    positionLabel.textColor = UIColor.secondaryLabelColor;
    UIStackView *displayRows = [[UIStackView alloc] initWithArrangedSubviews:@[displayContent, positionLabel, position]];
    displayRows.axis = UILayoutConstraintAxisVertical;
    displayRows.spacing = 8.0;
    [position addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
        ASFBSearchOnLeft = position.selectedSegmentIndex == 0;
        saveAndApply();
    }] forControlEvents:UIControlEventValueChanged];
    addAccordion(@"显示与搜索", displayRows, YES);

    UISegmentedControl *width = [[UISegmentedControl alloc] initWithItems:@[@"紧凑", @"标准", @"宽"]];
    width.selectedSegmentIndex = ASFBBarWidth <= 260.0 ? 0 : (ASFBBarWidth >= 340.0 ? 2 : 1);
    [width addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
        NSArray<NSNumber *> *values = @[@260.0, @300.0, @340.0];
        ASFBBarWidth = [[values objectAtIndex:width.selectedSegmentIndex] doubleValue];
        saveAndApply();
    }] forControlEvents:UIControlEventValueChanged];
    addAccordion(@"底栏尺寸", width, NO);

    UISlider *glass = [[UISlider alloc] init];
    glass.minimumValue = 0.08;
    glass.maximumValue = 0.55;
    glass.value = ASFBGlassAlpha;
    UISlider *selection = [[UISlider alloc] init];
    selection.minimumValue = 0.08;
    selection.maximumValue = 0.50;
    selection.value = ASFBSelectionAlpha;
    UILabel *glassLabel = [[UILabel alloc] init];
    glassLabel.text = @"液态质感";
    glassLabel.textColor = UIColor.secondaryLabelColor;
    UILabel *selectionLabel = [[UILabel alloc] init];
    selectionLabel.text = @"选中高亮";
    selectionLabel.textColor = UIColor.secondaryLabelColor;
    UIStackView *appearance = [[UIStackView alloc] initWithArrangedSubviews:@[glassLabel, glass, selectionLabel, selection]];
    appearance.axis = UILayoutConstraintAxisVertical;
    appearance.spacing = 6.0;
    [glass addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
        ASFBGlassAlpha = glass.value;
        saveAndApply();
    }] forControlEvents:UIControlEventValueChanged];
    [selection addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
        ASFBSelectionAlpha = selection.value;
        saveAndApply();
    }] forControlEvents:UIControlEventValueChanged];
    UISlider *lens = [[UISlider alloc] init];
    lens.minimumValue = 0.04;
    lens.maximumValue = 0.48;
    lens.value = ASFBLensAlpha;
    UILabel *lensLabel = [[UILabel alloc] init];
    lensLabel.text = @"着色透镜";
    lensLabel.textColor = UIColor.secondaryLabelColor;
    [lens addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
        ASFBLensAlpha = lens.value;
        saveAndApply();
    }] forControlEvents:UIControlEventValueChanged];
    [appearance insertArrangedSubview:lensLabel atIndex:2];
    [appearance insertArrangedSubview:lens atIndex:3];

    UISegmentedControl *style = [[UISegmentedControl alloc] initWithItems:@[@"液态玻璃", @"磨砂白"]];
    style.selectedSegmentIndex = ASFBFrostedWhite ? 1 : 0;
    [style addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
        ASFBFrostedWhite = style.selectedSegmentIndex == 1;
        saveAndApply();
    }] forControlEvents:UIControlEventValueChanged];
    UILabel *styleLabel = [[UILabel alloc] init];
    styleLabel.text = @"底栏风格";
    styleLabel.textColor = UIColor.secondaryLabelColor;
    UIStackView *styleRows = [[UIStackView alloc] initWithArrangedSubviews:@[styleLabel, style]];
    styleRows.axis = UILayoutConstraintAxisVertical;
    styleRows.spacing = 8.0;
    [appearance insertArrangedSubview:styleRows atIndex:0];

    addAccordion(@"玻璃外观", appearance, NO);

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    [close setTitle:@"完成" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
    UIButtonConfiguration *closeConfiguration = [UIButtonConfiguration plainButtonConfiguration];
    closeConfiguration.contentInsets = NSDirectionalEdgeInsetsMake(12.0, 16.0, 12.0, 16.0);
    close.configuration = closeConfiguration;
    close.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.70];
    close.layer.cornerRadius = 16.0;
    close.layer.borderWidth = 1.0;
    close.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.78].CGColor;
    [stack addArrangedSubview:close];
    [close addAction:[UIAction actionWithHandler:^(__kindof UIAction *_) {
        [panel dismissViewControllerAnimated:YES completion:nil];
    }] forControlEvents:UIControlEventTouchUpInside];
    [self.tabs presentViewController:panel animated:YES completion:nil];
}

- (instancetype)initWithTabs:(UITabBarController *)tabs {
    self = [super initWithFrame:CGRectMake(0.0, 0.0, 1.0, 1.0)];
    if (self != nil) {
        _tabs = tabs;
        self.backgroundColor = UIColor.clearColor;
        self.layer.cornerRadius = 27.0;
        self.layer.masksToBounds = NO;
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.16;
        self.layer.shadowRadius = 18.0;
        self.layer.shadowOffset = CGSizeMake(0.0, 8.0);
        UIBlurEffect *effect = [UIBlurEffect effectWithStyle:ASFBFrostedWhite ? UIBlurEffectStyleExtraLight : UIBlurEffectStyleSystemMaterialLight];
        _glassView = [[UIVisualEffectView alloc] initWithEffect:effect];
        _glassView.translatesAutoresizingMaskIntoConstraints = NO;
        _glassView.alpha = 0.92;
        _glassView.layer.cornerRadius = 27.0;
        _glassView.layer.masksToBounds = YES;
        [self addSubview:_glassView];
        _lensView = [[UIView alloc] init];
        _lensView.translatesAutoresizingMaskIntoConstraints = NO;
        _lensView.backgroundColor = [UIColor colorWithRed:0.80 green:0.88 blue:1.0 alpha:ASFBLensAlpha];
        _lensView.layer.cornerRadius = 27.0;
        _lensView.userInteractionEnabled = NO;
        [_glassView.contentView addSubview:_lensView];
        _glassLeadingConstraint = [_glassView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:ASFBSearchOnLeft ? 64.0 : 0.0];
        _glassTrailingConstraint = [_glassView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:ASFBSearchOnLeft ? 0.0 : -64.0];
        [NSLayoutConstraint activateConstraints:@[
            _glassLeadingConstraint,
            _glassTrailingConstraint,
            [_glassView.topAnchor constraintEqualToAnchor:self.topAnchor],
            [_glassView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [_lensView.leadingAnchor constraintEqualToAnchor:_glassView.contentView.leadingAnchor],
            [_lensView.trailingAnchor constraintEqualToAnchor:_glassView.contentView.trailingAnchor],
            [_lensView.topAnchor constraintEqualToAnchor:_glassView.contentView.topAnchor],
            [_lensView.bottomAnchor constraintEqualToAnchor:_glassView.contentView.bottomAnchor]
        ]];
        _selectionView = [[UIView alloc] initWithFrame:CGRectMake(0.0, 0.0, 48.0, 48.0)];
        _selectionView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:ASFBSelectionAlpha];
        _selectionView.layer.cornerRadius = 22.0;
        _selectionView.layer.masksToBounds = YES;
        [_glassView.contentView addSubview:_selectionView];
        [self rebuild];
    }
    return self;
}

- (void)rebuild {
    for (UIButton *button in self.buttons) {
        [button removeFromSuperview];
    }
    [self.searchButton removeFromSuperview];
    self.searchButton = nil;
    NSArray<UITabBarItem *> *items = self.tabs.tabBar.items;
    NSMutableArray<UIButton *> *buttons = [NSMutableArray arrayWithCapacity:items.count];
    BOOL appStoreLayout = [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.AppStore"] && items.count == 4;
    NSUInteger mainCount = appStoreLayout ? 3 : items.count;
    for (NSUInteger i = 0; i < mainCount; i++) {
        UITabBarItem *item = [items objectAtIndex:i];
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.tag = (NSInteger)i;
        button.accessibilityLabel = item.title ?: @"";
        button.accessibilityIdentifier = [NSString stringWithFormat:@"local.apelin.appstorefloatingbar.item.%lu", (unsigned long)i];
        [button setTitle:item.title forState:UIControlStateNormal];
        [button setImage:item.image forState:UIControlStateNormal];
        button.titleLabel.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
        button.imageView.contentMode = UIViewContentModeScaleAspectFit;
        UIButtonConfiguration *configuration = [UIButtonConfiguration plainButtonConfiguration];
        configuration.imagePlacement = NSDirectionalRectEdgeTop;
        configuration.imagePadding = 2.0;
        configuration.contentInsets = NSDirectionalEdgeInsetsMake(5.0, 2.0, 4.0, 2.0);
        configuration.titleTextAttributesTransformer = ^NSDictionary<NSAttributedStringKey, id> *(NSDictionary<NSAttributedStringKey, id> *attributes) {
            NSMutableDictionary *updated = [attributes mutableCopy];
            updated[NSFontAttributeName] = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
            return updated;
        };
        button.configuration = configuration;
        [button addTarget:self action:@selector(selectItem:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:button];
        [buttons addObject:button];
    }
    self.buttons = buttons;
    if (appStoreLayout) {
        UITabBarItem *item = [items objectAtIndex:3];
        UIButton *search = [UIButton buttonWithType:UIButtonTypeSystem];
        search.tag = 3;
        search.accessibilityLabel = item.title ?: @"搜索";
        search.accessibilityIdentifier = @"local.apelin.appstorefloatingbar.search";
        [search setImage:item.image forState:UIControlStateNormal];
        search.tintColor = [UIColor labelColor];
        search.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.72];
        search.layer.cornerRadius = 28.0;
        search.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.52].CGColor;
        search.layer.borderWidth = 1.0;
        search.layer.shadowColor = [UIColor blackColor].CGColor;
        search.layer.shadowOpacity = 0.16;
        search.layer.shadowRadius = 10.0;
        search.layer.shadowOffset = CGSizeMake(0.0, 5.0);
        [search addTarget:self action:@selector(selectItem:) forControlEvents:UIControlEventTouchUpInside];
        search.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:search];
        [NSLayoutConstraint activateConstraints:@[
            [search.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            (ASFBSearchOnLeft ? [search.leadingAnchor constraintEqualToAnchor:self.leadingAnchor] : [search.trailingAnchor constraintEqualToAnchor:self.trailingAnchor]),
            [search.widthAnchor constraintEqualToConstant:56.0],
            [search.heightAnchor constraintEqualToConstant:56.0]
        ]];
        self.searchButton = search;
    }
    if (buttons.count == 0) {
        return;
    }
    CGFloat width = 1.0 / (CGFloat)buttons.count;
    for (NSUInteger i = 0; i < buttons.count; i++) {
        UIButton *button = buttons[i];
        button.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint activateConstraints:@[
            [button.topAnchor constraintEqualToAnchor:self.topAnchor],
            [button.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [button.widthAnchor constraintEqualToAnchor:self.glassView.widthAnchor multiplier:width],
            [button.leadingAnchor constraintEqualToAnchor:i == 0 ? self.glassView.leadingAnchor : buttons[i - 1].trailingAnchor]
        ]];
    }
    [self refresh];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self refresh];
}

- (void)refresh {
    self.tabs.tabBar.hidden = ASFBEnabled;
    if (!ASFBEnabled) {
        self.hidden = YES;
        return;
    }
    self.hidden = NO;
    NSInteger selected = self.tabs.selectedIndex;
    CGFloat slotWidth = self.glassView.bounds.size.width / MAX((CGFloat)self.buttons.count, 1.0);
    BOOL appStoreLayout = [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.AppStore"] && self.tabs.tabBar.items.count == 4;
    self.selectionView.hidden = appStoreLayout && selected == 3;
    if (selected >= 0 && selected < (NSInteger)self.buttons.count) {
        [UIView performWithoutAnimation:^{
            self.selectionView.frame = CGRectMake(slotWidth * selected + (slotWidth - 48.0) / 2.0, 3.0, 48.0, 48.0);
        }];
    }
    for (UIButton *button in self.buttons) {
        BOOL active = button.tag == selected;
        UIColor *color = active ? UIColor.blackColor : [UIColor secondaryLabelColor];
        button.tintColor = color;
        [button setTitleColor:color forState:UIControlStateNormal];
        button.alpha = active ? 1.0 : 0.78;
    }
    if (self.searchButton != nil) {
        BOOL activeSearch = selected == 3;
        self.searchButton.tintColor = activeSearch ? UIColor.labelColor : [UIColor labelColor];
        self.searchButton.backgroundColor = [UIColor colorWithRed:0.80 green:0.88 blue:1.0 alpha:MIN(0.72, ASFBLensAlpha + (activeSearch ? 0.16 : 0.08))];
    }
}

- (void)selectItem:(UIButton *)button {
    if (self.tabs != nil && button.tag >= 0 && button.tag < (NSInteger)self.tabs.viewControllers.count) {
        self.tabs.selectedIndex = button.tag;
        [self refresh];
        os_log(FloatingBarLog(), "AppStoreCapsuleSelect index=%ld", (long)button.tag);
    }
}
@end

static ASFBFloatingBar *InstallCapsule(UITabBarController *tabs, UIWindow *window) {
    if (tabs == nil || window == nil || tabs.tabBar.items.count < 2) {
        return nil;
    }
    const char *name = class_getName([tabs class]);
    if (name == NULL) {
        return nil;
    }
    ASFBFloatingBar *capsule = (ASFBFloatingBar *)ActiveCapsule;
    if (capsule != nil && capsule.superview == tabs.view) {
        [capsule refresh];
        ASFBInstallWindowGesture(window, capsule);
        return capsule;
    }
    if (!ASFBEnabled) {
        tabs.tabBar.hidden = NO;
    }
    capsule = [[ASFBFloatingBar alloc] initWithTabs:tabs];
    capsule.translatesAutoresizingMaskIntoConstraints = NO;
    [tabs.view addSubview:capsule];
    [NSLayoutConstraint activateConstraints:@[
        [capsule.centerXAnchor constraintEqualToAnchor:tabs.view.centerXAnchor],
        [capsule.bottomAnchor constraintEqualToAnchor:tabs.view.safeAreaLayoutGuide.bottomAnchor constant:-8.0],
        [capsule.widthAnchor constraintEqualToConstant:ASFBBarWidth],
        [capsule.heightAnchor constraintEqualToConstant:60.0]
    ]];
    ActiveTabs = tabs;
    ActiveCapsule = capsule;
    capsule.hidden = !ASFBEnabled;
    ASFBInstallWindowGesture(window, capsule);
    os_log(FloatingBarLog(), "AppStoreCapsuleInstalled controller=%{public}s", name);
    return capsule;
}

@implementation ASFBWindowGestureDelegate
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return YES;
}
@end

static void ASFBRemoveWindowGesture(void) {
    UIGestureRecognizer *gesture = ActiveWindowGesture;
    UIWindow *window = ActiveGestureWindow;
    if (gesture != nil && window != nil) {
        [window removeGestureRecognizer:gesture];
    }
    ActiveWindowGesture = nil;
    ActiveGestureWindow = nil;
    ActiveGestureTarget = nil;
}

static void ASFBInstallWindowGesture(UIWindow *window, ASFBFloatingBar *target) {
    if (window == nil || target == nil) return;
    if (ActiveWindowGesture != nil && ActiveGestureWindow == window && ActiveGestureTarget == target) {
        return;
    }
    ASFBRemoveWindowGesture();
    ActiveGestureDelegate = [[ASFBWindowGestureDelegate alloc] init];
    UILongPressGestureRecognizer *gesture = [[UILongPressGestureRecognizer alloc] initWithTarget:target action:@selector(showSettings:)];
    gesture.delegate = ActiveGestureDelegate;
    gesture.minimumPressDuration = 0.5;
    gesture.numberOfTouchesRequired = 2;
    gesture.cancelsTouchesInView = NO;
    [window addGestureRecognizer:gesture];
    ActiveGestureWindow = window;
    ActiveGestureTarget = target;
    ActiveWindowGesture = gesture;
}

static void ASFBApplySettings(void) {
    ASFBLoadSettings();
    ASFBFloatingBar *capsule = (ASFBFloatingBar *)ActiveCapsule;
    if (capsule != nil) {
        UITabBarController *tabs = ActiveTabs;
        [capsule removeFromSuperview];
        ActiveCapsule = nil;
        if (tabs != nil) {
            UIWindow *window = tabs.view.window;
            if (window != nil && ASFBEnabled) {
                InstallCapsule(tabs, window);
            } else if (tabs != nil) {
                tabs.tabBar.hidden = NO;
            }
        }
    }
}
static void SampleBottomViews(UIView *view, UIWindow *window, NSUInteger depth, NSUInteger *remaining) {
    if (*remaining == 0 || depth > 9 || view.hidden || view.alpha < 0.01) {
        return;
    }
    CGRect frame = [view convertRect:view.bounds toView:window];
    if (frame.origin.y + frame.size.height < window.bounds.size.height - 170 ||
        frame.origin.y > window.bounds.size.height) {
        return;
    }
    NSString *identifier = view.accessibilityIdentifier ?: @"";
    os_log(FloatingBarLog(), "BottomView depth=%lu class=%{public}s id=%{public}@ frame=(%.0f,%.0f,%.0f,%.0f)",
           (unsigned long)depth, class_getName([view class]), identifier,
           frame.origin.x, frame.origin.y, frame.size.width, frame.size.height);
    --*remaining;
    for (UIView *child in view.subviews) {
        SampleBottomViews(child, window, depth + 1, remaining);
    }
}

static void SampleAppStoreHierarchy(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) {
            continue;
        }
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (!window.isKeyWindow || window.rootViewController == nil) {
                continue;
            }
            UIViewController *root = window.rootViewController;
            os_log(FloatingBarLog(), "AppStoreSample root=%{public}s childCount=%lu",
                   class_getName([root class]), (unsigned long)root.childViewControllers.count);
            if ([root isKindOfClass:[UITabBarController class]]) {
                InstallCapsule((UITabBarController *)root, window);
            } else {
                os_log(FloatingBarLog(), "AppStoreCapsuleSkipped rootIsTabBar=0");
            }
            for (UIViewController *child in root.childViewControllers) {
                os_log(FloatingBarLog(), "AppStoreSampleChild class=%{public}s", class_getName([child class]));
            }
            NSUInteger remaining = 70;
            SampleBottomViews(root.view, window, 0, &remaining);
        }
    }
}

static void LogOfficialTabs(UITabBarController *controller) {
    UITabBar *bar = controller.tabBar;
    NSArray<UIViewController *> *controllers = controller.viewControllers;
    NSArray<UITabBarItem *> *items = bar.items;
    os_log(FloatingBarLog(), "AppStoreTabs controller=%{public}s count=%lu items=%lu selected=%ld barHidden=%d",
           class_getName([controller class]), (unsigned long)controllers.count,
           (unsigned long)items.count, (long)controller.selectedIndex, bar.hidden);
    for (NSUInteger i = 0; i < items.count; i++) {
        UITabBarItem *item = [items objectAtIndex:i];
        NSString *pageClass = i < controllers.count ? NSStringFromClass([[controllers objectAtIndex:i] class]) : @"(none)";
        os_log(FloatingBarLog(), "AppStoreTab index=%lu title=%{public}@ page=%{public}@ image=%d selectedImage=%d enabled=%d badge=%{public}@",
               (unsigned long)i, item.title ?: @"", pageClass, item.image != nil,
               item.selectedImage != nil, item.enabled, item.badgeValue ?: @"");
    }
}

static void HookedViewDidAppear(UIViewController *self, SEL _cmd, BOOL animated) {
    if (OriginalViewDidAppear != NULL) {
        OriginalViewDidAppear(self, _cmd, animated);
    }
    UIWindow *window = self.viewIfLoaded.window;
    if (window == nil) {
        return;
    }
    UIViewController *root = window.rootViewController;
    if (root != nil && LastRootClass != [root class]) {
        LastRootClass = [root class];
        os_log(FloatingBarLog(), "AppStoreRoot controller=%{public}s children=%lu",
               class_getName([root class]), (unsigned long)root.childViewControllers.count);
        for (UIViewController *child in root.childViewControllers) {
            os_log(FloatingBarLog(), "AppStoreRootChild controller=%{public}s", class_getName([child class]));
        }
    }
    UITabBarController *tabs = self.tabBarController;
    if (tabs == nil && [self isKindOfClass:[UITabBarController class]]) {
        tabs = (UITabBarController *)self;
    }
    if (tabs != nil && LastTabClass != [tabs class]) {
        LastTabClass = [tabs class];
        LogOfficialTabs(tabs);
    }
    if (tabs != nil) {
        InstallCapsule(tabs, window);
    }
}

__attribute__((constructor)) static void FloatingBarInitialize(void) {
    ASFBLoadSettings();
    os_log(FloatingBarLog(), "ApelinLoaded %{public}s in %{public}s", APELIN_BUILD_ID, getprogname());
    if (![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.apple.AppStore"]) {
        return;
    }
    Class controller = objc_getClass("UIViewController");
    if (controller != Nil) {
        MSHookMessageEx(controller, @selector(viewDidAppear:),
                        (IMP)HookedViewDidAppear, (IMP *)&OriginalViewDidAppear);
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ SampleAppStoreHierarchy(); });
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(12 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ SampleAppStoreHierarchy(); });
    });
}
