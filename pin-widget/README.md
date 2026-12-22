- v3.36 主 App+小组件整套直接使用 sennnen/plain 源码（用户 2026-12-22 令「这里的设置完全复刻今早那个app 改为中文」「直接用它的」；MIT，LICENSE-plain.txt 随包）：App/（EditorView 列表编辑/预览、AddAppsView 苹果目录+App Store 搜索+手填 Bundle ID、CityView 天气城市、Launcher 打开应用、PlainApp 入口）、Shared/（Model 列表/外观/App Group 同步、LauncherView 文字列表、Extras 天气日程）、Widgets/（PlainWidgets 逐格应用1-11 对位直跳、Transparent.m 透明）、Config/project.yml 原样搬入，只改中文界面（设置项/外观选项/苹果应用名/天气词/小组件编辑标题）、标识（com.donk.pinwidget、group.com.donk.pinwidget、快捷跳转、scheme pinwidget、版本 3.36/57）与编辑页脚注加版本行。构建改 plain 的 Xcode 工程整编（xcodegen+xcodebuild，元数据 Xcode 同源生成，不再手工收割）。主 App 旧 URL 设置删净（已添加网格/scheme 列表/已安装/添加动作/列数，src/main.m 只剩兼容 workflow 检查的桩不编译，旧 widget/ 直跳网格代码删除）。小组件 kind 回 plain 的 launcher、文字列表显示（无图标）、中/大/超大三尺寸，桌面旧直跳网格须删掉重新添加「快捷跳转」。未选槽位照 plain 原样经主 App 打开（主 App 内先私有 LSApplicationWorkspace 按 bundleID、后 scheme 兜底，这是 plain 原代码）。整工程部署 iOS 27：16.5 测试机装不了主 App、Today 随包用不上（Today/Direct appex 仍手工注入保留结构，Today 数据冻结旧存档）。未真机验，通过标准：主 App 中文列表编辑保存后小组件文字列表同步、编辑选应用1对位点按直达不闪、未选点按经主 App 打开、透明。
- v3.35 全面删除 URL 小组件（用户 2026-12-22 令「是不是因为和URL冲突 全面删除URL」；v3.34 真机编辑选了应用1备忘录/应用2拼多多、桌面直跳网格仍占位「长按编辑，选应用」，删重加也不行）：PinWidgetExtension 只剩直跳网格一个小组件，widget/Widget.swift（URL 网格注册/渲染/@main bundle）与 src/Shared.swift（信封同步，直跳与 Today 都不用）删除、不再编进扩展与元数据收割包，@main bundle 移入 DirectGridWidget.swift 且不再 if #available 分支；透明钩子改无差别全透明照 plain（不再扫 kind）；intent 去 @available 与 description 照 plain 原形（部署已 27）。配置存放核查（用户疑「没写入设置、设置里是URL的」）：plain 的 LauncherConfig 也只定义在 Widgets 扩展一份、主 App 无 intent 无元数据（project.yml 实查：intent 在 Widgets/PlainWidgets.swift，Shared 进双 target 但 intent 不在 Shared），编辑保存的选择由系统按小组件实例存、运行时经 provider 的 configuration 参数送进扩展，不写主 App 设置；故主 App 纯 ObjC、intent 只在扩展不是配置送不到的原因，v3.35 不给主 App 加 intent/元数据。元数据收割其余核查：intent 标识 DirectGridConfigurationIntent、参数 app1…app11 SystemShortcut?、bundle id com.donk.pinwidget.widget、module PinWidgetExtension、部署 27 与 plain 形态一致，未动；与 plain 剩余差异是元数据手工收割（plain 为 Xcode 工程生成）与 kind 名较长。主 App 本体与 Today 负一屏保留不动，主 App reloadAllTimelines 保留无害。桌面旧 URL 网格装新版后消失/失效，须删掉。版本 3.35（build 56），四份 Info.plist+页脚同步。未真机验，通过标准：小组件库只剩直跳网格、选应用出「应用N」格且点按直达不闪主 App。
- v3.34 修直跳配置绑不上（v3.33 真机照片实证：上面直跳网格透明生效、下面 URL 网格白底，但直跳 7 格无一绿点、点按仍跳主 App，即 configuration 的 app1…app11 运行时全 nil 静默回退 Link）：根因判断为元数据按 iOS 27 收割、appex 二进制却部署 14 + AppIntents 弱链接 + 默认 Swift 6 语言模式，与 plain（整工程部署 27、Xcode 同源生成元数据、强链接、SWIFT_VERSION 5.0）三处不一致，系统认配置界面能选、运行时参数送不进格子。修法照 plain 对齐：PinWidgetExtension 整体部署升 27（TransparentDirect.m 同步）、AppIntents 强链接、swiftc 加 -swift-version 5，widget/Info.plist MinimumOSVersion 改 27.0；格子 .id() 加入绑定状态 direct/link 防旧 Link 残留。代价明说：iOS 16.5 测试机桌面 URL 网格随 appex 没了，Today 独立扩展与主 App 部署 14 不受影响；只升直跳部分做不到（单 appex 单部署目标，拆 appex 重蹈不进小组件库）。透明/kind 名/App Group 不动。显示口径同版改（用户 2026-12-22 令「直跳网格不跟URL同步，只显示我选的应用」）：直跳网格不再读主 App 信封/已添加列表，只渲染编辑里已选槽位（通用格闪电+「应用N」按槽位顺序排，绿点去掉、显示的全是直跳），一个没选显示「长按编辑，选应用」；URL 网格保留不动。版本 3.34（build 55），四份 Info.plist+页脚同步。未真机验，通过标准：选了应用就出现对应「应用N」格且点按直达不闪主 App。
- v3.33 直跳网格透明背景（用户 2026-12-22 令参考 sennnen/plain 做透明部件，MIT 学方法改写）：新增 widget/TransparentDirect.m 编进 PinWidgetExtension，constructor 里 swizzle 私有 CHSWidgetDescriptor 的 encodeWithCoder:，编码前扫 NSString ivar 认 kind，只把直跳网格 PinWidgetDirectGridV331 的 _preferredBackgroundStyle 改 1（透明），URL 网格白底不动好区分；认不出 kind/类不存在静默回退正常背景。直跳视图 containerBackground 改 Color.clear，字色按 showsWidgetContainerBackground 切（无背景白字+黑阴影压壁纸，有背景走主色）。限制照 plain：默认/深色图标样式全透明，透明/着色图标样式系统照样画玻璃层去不掉。版本 3.33（build 54），四份 Info.plist+页脚同步，kind 名/entitlements/App Group 不动。未真机验。
- v3.32 修直跳网格「新选择的没出现」（v3.31 真机实证网格同步正常、选的应用没出现）：根因画面只渲染主 App 已添加动作，选的位置超出列表数连格子都不渲染。改渲染格数=max(已添加动作数, 最高已选序号)，超出列表的已选格渲染通用格（灰底闪电+「应用N」，系统不给所选应用图标名称）点按直达，未选超出格留空位保位置；已选格右上角绿色小圆点标记分清直跳/转跳；主 App 刷新改 reloadAllTimelines 覆盖直跳网格 kind（kind 23 字节超 small string 上限没法内联传参，kind 名不改免已添加小组件丢失）。版本 3.32（build 53），四份 Info.plist+页脚同步，URL 网格/Today/entitlements 不动。未真机验。
- v3.31 逐格选直跳网格（用户 2026-12-22 同意试）：学 sennnen/plain（MIT，只学结构不抄代码）——配置意图逐个声明「应用 1…应用 11」可选 SystemShortcut? 参数不用数组（数组版 v3.24-v3.29 选了不显示），画面用自家列表渲染（主 App 已添加动作图标+名称、顺序/列数跟主 App），按位置对位叠 Button(RunSystemShortcutIntent) 直达、未选格回退 Link 主 App 转跳（不用 plain 的私有 LSApplicationWorkspace/透明背景）。新网格编进已被系统认的 PinWidgetExtension（部署 14、@available iOS 27、元数据生成进同一 appex 并校验 app1/app11），URL 网格/Today/旧单个「快捷直跳」appex 全保留并存；底子是现行恢复的 v3.23，版本号接分支已用过的 3.30 往后取 3.31（build 52），四份 Info.plist+页脚同步。添加：小组件库选「直跳网格」，长按编辑逐格选应用，第 N 格选的要和主 App 第 N 个已添加动作对上。未真机验库里出现、逐格选后有内容、点按直达不闪。
- v3.23 顶部预览默认五列与小组件同尺寸，列数 3-6 可调并随信封同步 Widget/Today，改后立刻 reload；上下圆角卡片。未真机验。
- v3.22 顶部已添加框：四列图标网格+名称，添加后下方不再显示、移除后回到下方；下方只显示未添加（绿色+添加）；上方常规不显红减号，长按进编辑显减号点按移除，编辑态长按拖动排序。诊断数字去掉照旧。未真机验。
- v3.21 UI 精简：状态行整行删（诊断数字全去），只留页脚版本号；编辑页标签/按钮、已安装页头部、弹窗、小组件说明文案精简。功能未动。未真机验。
- v3.20 修闪退：v3.19 已安装取图标回调时页面已退出，ws.actions 为 nil 还 SaveActions，NSJSONSerialization 抛异常 SIGABRT（.ips 实证）。保存前清洗动作只留字符串/数字/布尔，NSData 转 base64、NSURL 转字符串，list 为 nil 不存；fetchIcon 强引用 actions。直跳 appex 在包：小组件库「快捷直跳」，添加时选应用。未真机验。
- v3.19 已装检测：主 App「已安装」入口，内置 42 个常用 App 名单（名称+scheme）逐个 canOpenURL 探，LSApplicationQueriesSchemes 同步 42 个（上限 50 内）；只显示探到的，点按一键加成动作进小组件并顺带 App Store 取图标，探不到明示，不在名单里的手动添加照旧。未真机验。
- v3.18 修跳两遍：转跳单飞（openInFlight+代次），didBecomeActive 只在首跳明确失败或超时2秒未回调时补跳，成功回调清 pending。
- v3.17 瘦身启动：主 App 去 Swift（删 WidgetReloader.swift），WidgetCenter 定向刷新改 dlopen WidgetKit 直调 Swift ABI 符号（small string 传 kind），只在 reload 时加载；主二进制只链 UIKit/Foundation，构建脚本校验无 libswift。状态行不再查桌面 kinds，靠同步诊断判读。
# 快捷跳转 v3.16

照 Pin 样式的小组件 URL 跳转：主 App 编辑动作（名称/URL Scheme/图标/颜色），桌面小组件图标网格点按跳转。

- bundleId com.donk.pinwidget，小组件 com.donk.pinwidget.widget，App Group group.com.donk.pinwidget
- IPA 已 ad-hoc 把 App Group entitlements 签进主 App 与小组件（v2.1，旧构建没签进包所以签名时被去掉）；自己证书签装时签名工具须保留 entitlements，不要清空权限
- 默认动作：微信/支付宝/扫一扫/淘宝/抖音/小红书/设置/相机
- 小组件小 4 个（2 列）、中 10 个（5 列）、大 20 个（5 列），图标 38pt
- 「快捷跳转」小组件点按走 Link 转跳 pinwidget://（自定义 scheme 深链，闪浅色页一下）；v1.6 新增 iOS 27「快捷直跳」小组件：RunSystemShortcutIntent 系统直跳不闪，长按编辑小组件亲自选 App/快捷指令（系统限制，主 App 列表不能自动同步、图标显示名称）；v1.7 修 iOS 27 SDK 强制 UIScene 生命周期（v1.6 启动闪退）
- 软件内显示版本 3.16
- 构建：GitHub Actions xcode-27 runner 跑 build-mac.sh（直跳 appex 生成 App Intents 元数据）

- v1.8：后台快照改显示列表（去遮罩/空白根视图）；自定义图标改 36pt 圆角小图标+小组件预览网格（照启动器样式）；直跳小组件排第一并标注推荐，旧 URL 小组件标注会闪
- v1.9：修小组件实时刷新（WidgetCenter 是 Swift-only，旧 ObjC 运行时调用从没生效，改 Swift helper 编入主 App，保存即 reloadAllTimelines；App Group 未生效时状态行红字明示）；主 App 状态行查桌面实际小组件种类（旧 URL 会回主 App/直跳不闪一眼分清）；预览可编辑：下方列表点 + 添加到上方预览、长按预览拖动实时排序、编辑状态右上角 × 移除（inWidget 字段，旧数据兼容）
- v2.0：UI 按 Corner Nook 重构（DESIGN.md + src/DesignTokens.h 统一 Token，参考图 https://stringers.io/styles/refs/corner-nook.jpg 因抓取无文本未直接查看，按 DESIGN.md 数值落地）：雾灰画布/无边框白面/墨色 hero 咬口嵌白胶囊/番茄点/SF Rounded/分离悬浮 dock（液态玻璃，26+ UIGlassEffect、以下 ultraThin）/深色 token；保留全部原有功能（直跳+URL 深链+自定义图标+预览编辑+/×/排序+实时刷新+状态行）。长按闪退双修：预览长按不再 reloadData 同帧拖动（可见 cell 显 ×+layoutIfNeeded+查返回值，拖动中不刷表）；构建不再把 appex 的 Metadata.appintents 拷进主 App（有元数据无代码，长按编辑/预览解析嫌疑），主 App 加签后自检（appex/元数据被签名丢弃明示）。直跳/URL 格子整格可点（点空白回主 App 是系统默认）。开源学法：Launcher/Plain Launcher 固定槽位+图标 override、Scripting 数组参数实证、flowflow 元数据配方（学方法不抄代码）
- v2.0 追加：小组件展示顺序按 App 内排序（URL 小组件本就保序；直跳小组件按同名动作在 App 里的位置重排展示，未同名排后保原序），直跳图标参考 App 内同名动作的自定义图标/符号色（无同名用轮换底色+名称字）；跳转仍系统直跳。需 App Group 生效且 App 内动作名与所选 App 名一致才对得上
- v2.1：干净液态 UI 重做（去过大黑 hero，紧凑玻璃头卡+蓝色强调；列表行卡改 PinCell layoutSubviews 按最终 bounds 算 frame，修 v2.0 白卡只剩右侧错位）；App Group 修复：新增 widget/PinWidgetExtension.entitlements，build-mac.sh ad-hoc 签名把 group.com.donk.pinwidget 签进 App+appex 并回读校验
- v2.2：全新现代化大胆设计（靛紫→蓝→青渐变大卡+光晕圆+大字标题，紫色强调，抛弃黑 hero/番茄）；含 v2.1 行卡错位修复与 App Group entitlements 签进包
- v2.3：简约启动器版面（照启动器图）：去掉渐变 hero 大卡与悬浮 dock，白底普通列表；上方框=小组件预览只展示已添加（左上角红色减号常显移除、长按拖动排序），下方列表绿色 + 添加到上方、已添加灰 ✓，只有添加的才在小组件展示。App Group 图标没同步定责：权限已签进包，但重签时签名工具清空 entitlements 或描述文件里没建 group.com.donk.pinwidget，系统就把权限去掉；v2.3 状态行用 SecTask 读签名内 entitlements 分清两种丢法并明示，entitlements 两份文件+签名说明.txt 随包放进 .app，签名工具选自定义 entitlements 导入、证书后台建 group 并勾进两个 App ID 的描述文件、不改 bundleId 即可生效；签不出时替代用「快捷直跳」小组件（不依赖 App Group）

- v2.4：修 v2.3 启动闪退——SecTaskCopyValueForEntitlement 第二参须 CFStringRef，v2.3 误传 C 字符串，系统当 NSDictionary 查 key 解引用崩（.ips 实证 buildHeader）；改 CFSTR。
- v2.5：常规状态预览不显示红色减号（照启动器图），点右上角「编辑」或长按预览进编辑状态才显减号移除、拖动排序，「完成」退出；去掉红色 App Group 提醒（状态行/页脚不再红字，SecTask 诊断一并去除）；直接跳转为主：状态行与页脚先讲「快捷直跳」不回主 App，URL 动作列表为辅。
- v2.6：下方列表添加路打通——未添加显示绿色 + 点按添加到上方预览，已添加显示绿色 ✓ 点按直接移除（v2.5 全已添加时灰 ✓ 点了没反应、看不到加号）；分区头明示「绿色 + 添加到上方，绿色 ✓ 点按移除」；走系统跳转为主不变（快捷直跳排第一、状态行/页脚先讲直跳）。
- v2.7：只留系统直跳小组件，删除 URL 转跳小组件（桌面旧的会失效，删掉重新添加「快捷直跳」），点按再不回主 App；不用 App Group 同步方案：直跳的选择与顺序由系统存在小组件配置里（长按编辑选应用并排序），图标按名称认内置目录（微信/支付宝/QQ/微博/京东/美团/高德等编进小组件，不靠同步），App Group 生效时仍优先认 App 内同名自定义图标与排序。iOS 27 以下无小组件（bundle 可用性标注 iOS 27，WidgetBundleBuilder 不支持 if/else 分支）

- v2.8：删主 App 小组件预览区（直跳选择/顺序在小组件长按编辑里定，列表只作名称/图标参考，绿色 +/✓ 添加路一并去掉，右上角只留添加）；负一屏点不动定责修复——v2.7 删了旧 URL 小组件 kind "PinWidget"，系统保留已放置旧位成死位（界面还在、点按无反应），v2.8 旧 kind 也注册成同款直跳「快捷直跳（旧位兼容）」，负一屏旧位长按编辑选应用即复活；timeline 不再 .never，30 分钟定期重渲染（防负一屏旧快照挂死 + iOS 27 直跳后按钮卡死已知问题）

- v2.9：修长按编辑选了应用小组件实际没内容——v2.8 配置意图用 `[SystemShortcut]` 数组参数，编辑页能选（新聊天/抖音照片实证）但数组值传不进 timeline provider，视图一直空；SystemShortcut 官方示例只有单个参数，改固定槽位：20 个可选单参数「应用 1…应用 20」逐格选，未选不显示，小 4/中 10/大 20 照旧。旧数组选择作废，升级后长按编辑重新逐格选。构建加验元数据含 slot1/slot20

- v3.0：修小组件不显示图标（白底小粉块+灰条=空状态）——v2.8 数组、v2.9 固定槽位编辑页都能选但视图一直空，共同点是配置意图只编进扩展、Metadata.appintents 只放扩展一份，系统解析不到选择（flowflow 实证缺主 App 份静默拒绝；Xcode 里意图文件是双 target 成员）。改 src/DirectIntent.swift 双编进主 App+扩展、元数据两边各一份；参数回 Scripting 数组路线 `[SystemShortcut]?` 可编辑列表（加/删/排序）；格子图标兜底（同名目录符号/首字/闪电+应用N），44pt 图标+11pt 名称固定尺寸。旧槽位选择作废，长按编辑重新添加

- v3.1：深学定责——官方/GitHub 实证全是单个可选 SystemShortcut?，数组无实证；改 20 逐格槽位、扩展部署目标升 27、意图与元数据只放扩展（撤 v3.0 双编）、新 kind PinWidgetDirectV31 清旧配置、旧位独立意图、promptsForUserConfiguration。装后须删旧小组件重新添加再逐格选

- v3.2：恢复最开始那样——直跳（RunSystemShortcutIntent）v2.7-v3.1 四版选了应用小组件始终无内容，用户令整段删除，回到 URL 小组件五列网格（v1/v2.6 路线）：StaticConfiguration kind 回最初的 "PinWidget"（桌面/负一屏已放旧位原地变回网格，v3.1 直跳旧位 PinWidgetDirectV31 删掉重加）、PinStore.load 读 App Group 已添加动作、Link 跳 pinwidget://open?u= 主 App 转跳（闪一下浅色页）、小 4（2 列）/中 10/大 20（5 列）、扩展部署目标回 14。主 App 恢复绿色 + 添加/绿色 ✓ 移除（v2.6 添加路，预览区按 v2.8 令不恢复）、左上「编辑」拖动排序=小组件顺序；src/DirectIntent.swift 与内置图标目录删除

- v3.4：修删空回默认——主 App/WidgetKit/Today 三处读取都把空数组当无存档，动作删完小组件又显示默认 8 个。改为存档存在即以存档为准（空就是空、显示添加提示），只有从没存过才给默认；保存时双份 synchronize 后 reloadAllTimelines 同步刷新
- v3.3：学 PIN 的老式 Today 小组件（用户视频实证 iOS 16 负一屏点 PIN 图标直接进淘宝/邮箱/文件，不回 PIN）——那不是快捷指令也不是 iOS 27 直跳，是 iOS 8-17 的 Today 扩展（NCWidgetProviding，活 UIKit 视图），点按 `[extensionContext openURL:目标]` 直接跳别的 App。新增 today/TodayViewController.m + PinTodayExtension.appex（com.donk.pinwidget.today，com.apple.widget-extension），五列网格收起 10/展开 20（显示更多），数据与桌面版共用 App Group 已添加动作、自定义图标照旧，无存档默认 8 个。限制：iOS 18 起系统移除老式 Today 扩展，主力机 iOS 27 负一屏不会出现（桌面 WidgetKit 版照旧转跳闪一下）；测试机 iOS 16.5 负一屏底部「编辑」添加「快捷跳转」即直跳。不 import NotificationCenter 头（自声明 category+weak link），新 SDK 删头也能编

- v3.5：修 App Group 同步（v3.4 删空后小组件仍冒默认 8 个实证）——共享存档没到小组件：签名去掉 App Group 权限时主 App 写 standard、小组件读自己 standard 永远默认，placeholder 还返回默认、启动不重刷。改信封存档 {ts,actions} 三通道（group defaults/group 容器文件/standard）认最新；主 App 本机开 127.0.0.1:18923 同步口，小组件/Today 刷新时直连取最新并缓存进自己沙盒，不依赖 App Group；小组件/Today/placeholder 无存档显示添加提示、永不回默认，默认只由主 App 首开播种；启动/回前台重存+刷小组件，状态行灰字明示 App Group 是否生效。打开主 App 后小组件即同步，删空就是空

- v3.6：直跳分流+仓库预设——桌面 WidgetKit 自定义 scheme（微信/淘宝等）系统只交宿主 App 转跳，无直达通道（真直跳只有 iOS 17 以下 Today 负一屏、iOS 27 系统快捷方式选择但配置传不进已删）；http/https 改 iOS 18+ OpenURLIntent 直开 Safari/对应 App 不回主 App。预设用户仓库 lu2412/repo links.js 网址 12 条（我的源仓库/跳转Sileo/Cloudflare/节点后台/我的cf机场/Hnekoc/kitty机场/短信接码/App Store图标/大师兄影视/我的导航站/我的越狱源），默认未添加、列表绿色 + 添加，只补一次删后不重冒

- v3.7：再攻 iOS 27 直跳（用户令「想想办法」，桌面直达淘宝）——前四版失败形态全与官方示例不同（数组/可选槽位/抽值进自有 entry/同 appex 部署 14）。这版单独一个 iOS 27 appex（com.donk.pinwidget.direct，部署 27，URL 网格 appex 保持 14），照官方原形：单个非可选 @Parameter SystemShortcut、entry.configuration.shortcut 直透传给 RunSystemShortcutIntent、promptsForUserConfiguration 添加时先选应用；元数据 appintentsmetadataprocessor 带 --bundle-identifier+部署 27 生成进直跳 appex 并校验 shortcut 参数提取到。一个实例直达一个应用（淘宝），多个应用添加多个实例。五列网格/Today/https 直开照旧。未真机验：添加「快捷直跳」选淘宝后显示名称、点按直达淘宝不回主 App

- v3.8：修 v3.7 编译失败——元数据生成回退手写 swiftc -emit-const-values，出 2 字节空数组，appintentsmetadataprocessor 报 Extracted no relevant symbols（v1.6 已实证此路不通）。恢复 flowflow 配方：直跳源码装进 SPM 包用 xcodebuild 编一遍，从 DerivedData 收割 Xcode 生成的 .swiftconstvalues 再喂 processor，校验意图与 shortcut 参数都在。功能同 v3.7，未真机验

- v3.9：修 v3.8 编译失败 AppIntent unresolved——DirectWidget import 顺序 AppIntents 居首、全部类型显式 @available(iOS 27.0, *)、配置意图显式 AppIntent+WidgetConfigurationIntent 双 conformance 不靠继承推断；Widget.swift 改 #if canImport(AppIntents) 条件导入、OpenURLIntent 分支同守卫；build-mac.sh 直跳 appex 显式 -framework AppIntents/WidgetKit/SwiftUI、URL appex -weak_framework AppIntents（部署 14，框架 iOS 16+）、SPM 包 linkerSettings 声明三框架、xcodebuild 写死 IPHONEOS_DEPLOYMENT_TARGET=27.0、processor 带 --bundle-identifier com.donk.pinwidget.direct。功能同 v3.8，未真机验

- v3.10：修编译跑错 workflow——build.yml 触发限制为 pin-widget-build 分支 + pin-widget/** 路径（原 on:[push] 无限制、文件名 build.yml 与 Theos 构建同名易混），job 加分支守卫与 pin-widget/build-mac.sh 存在校验、artifact 缺失报错；功能同 v3.9，未真机验

- v3.11：修 v3.10 编译失败 unknown argument -weak_framework——swiftc 不认 clang 的 -weak_framework，URL appex 改 -Xlinker -weak_framework -Xlinker AppIntents 经 linker 弱链接（部署 14、AppIntents iOS 16+ 不变）；Today clang 的 -weak_framework NotificationCenter 合法保留。功能同 v3.10，未真机验

- v3.12：修 v3.11 编译失败 shortcut 参数必须可选——WidgetConfigurationIntent 参数改 `SystemShortcut?` 可选，视图 if let 解包后原样透传给 RunSystemShortcutIntent（不抽值存储），未选时显示「长按编辑选择应用」；功能同 v3.11，未真机验

- v3.13：用户照片定预设 10 条（文件 shareddocuments://aaaa/邮箱 Message:///备忘录 mobilenotes:///淘宝 taobao:///京东 openApp.jdMobile:///记账 qianji:///sg sg:///快捷指令 shortcuts:///alook Alook:///抖音 awemesso://），默认未添加、绿色 + 添加、补一次删后不重冒、按 URL 去重，其余仓库条目不加；转跳无感化——冷启动转跳不建列表/不亮窗口/不读存档刷小组件，拿到目标立刻 openURL，UI 推迟到确认非转跳才建，热启动先盖同色底，启动色跟随深浅色（浅白/深黑）。纯透明做不到（系统启动快照不透明，v1.4 黑闪/v1.5 白闪实证），仍可能有一瞬同色底。未真机验

- v3.14：修小组件不同步（用户照片：桌面只剩一个淘宝、图标还是微信兔子，新增/添加的跳转没进小组件）——定责：保存后本有 reload，但每次打开/回前台/保存都 reloadAllTimelines 把系统刷新预算耗尽，真正变更时 reload 被忽略只能等 30 分钟 timeline；timeline 真跑时主 App 已挂起、127.0.0.1 同步口连不上读旧缓存；Swift 合成 Codable 一条缺字段整档解码失败回退旧缓存；重复 id 让 ForEach 图标串位。修法：内容没变不 bump ts 不 reload、变了才定向 reloadTimelines(ofKind:PinWidget)、退后台新存档未被取走再 reload+后台保活同步口、同步口多线程、Widget/Today 直连改裸 socket 0.8s 短超时、snapshot 也取最新、timeline 兜底 30→10 分钟、PinAction 容错解码、id 缺失/重复主 App 修复+小组件按位置 identity。顺带「已安装」入口：运行时反射私有接口读已装 App（不链接私有符号），读不到明示，点按一键添加（scheme 取到用 scheme、取不到 bundleId 占位说明）。未真机验

- v3.15：用户真机 v3.14 仍只一个淘宝（微信图标）、已全部添加没同步，令去除读取 App、加 App Store 图标下载。定责：①旧版已全部添加、升级内容没变，v3.14「没变不 bump 不 reload」从未推送；②补刷判断靠进程内 gLastReloadJSON，冷启动为 nil，回前台/退后台永远不补刷；③小组件直连取到最新存档后还比 ts，旧缓存 ts 更大就丢新存档读旧缓存；④同步口 bind 失败 dispatch_once 不再重试。修法：首开强制 bump ts（大于旧存档）+定向 reload、取走记录落盘 pin_last_served_* 按 ts 判断补刷（节流 20 秒、桌面没放不刷）、直连取到即真值无条件采用（Widget/Today 同修、非阻塞 connect 0.8s）、同步口失败可重试、状态行显示已添加数/存档时间/小组件取走数与时间、格子 identity 改动作 id+图标长度防串位。去除「已安装」整段（入口+私有接口代码全删）。编辑页加「从 App Store 取图标」：按名称走 iTunes Search API（country=CN）列前 6 个选、下载 artworkUrl512 缩 120 存 icon、保存后同步；另加清除自定义图标。未真机验

- v3.15 重推：run #47 报 pin-widget/PinWidget.swift:1256 字符串未闭合，核查本地与仓库 pin-widget-build 分支均无此文件（主 App 为 src/main.m，Swift 仅 Shared/WidgetReloader/Widget/DirectWidget/App），出错行「在 Finder 中显示」全仓搜不到，应是认错 run；本次只改 README 重新触发 build-pinwidget，功能代码未动。

- v3.16：转跳再快——冷启动不建窗口/空根视图拿到目标立刻 openURL，窗口推迟到确认非转跳才建；热启动不盖层直接跳；URL 快路解析。跳转动画由系统定（点小组件先放大宿主再切目标、两段；点图标一段），App 改不了，只能靠快+同色底不显眼
