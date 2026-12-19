- v3.25 直跳并入小组件扩展：用户照片实证小组件库只有图标网格三尺寸、没有直跳网格/快捷直跳——单独 iOS 27 appex（部署 27>主 App 14）自 v3.7 起从未被系统认，签名工具还易去掉不在描述文件里的 appex。改直跳源码编进已被系统认的 PinWidgetExtension（部署 14、@available iOS 27 守卫、AppIntents 弱链接），元数据生成进同一 appex（bundle id com.donk.pinwidget.widget），删单独直跳 appex；构建加 appex 结构核查（两 kind+元数据在小组件扩展、无单独直跳 appex）。签时须全签扩展（PlugIns 两个 appex 都签、保留 entitlements）。未真机验库里出现直跳网格、选后有内容、点按直达。
- v3.24 数组网格直跳：学 hmatt1/ios-shortcut-launcher-widget（MIT，学方法不抄代码）可选数组 [SystemShortcut]? 多选、entry 直持 configuration、逐格 Button(RunSystemShortcutIntent)，意图只在直跳扩展主 App 无第二份；新 kind PinWidgetDirectGridV324「直跳网格」，旧单个「快捷直跳」保留；列数读信封 columns 跟 pin_columns 同步、读不到默认五列；小/中两行大四行。添加：小组件库选「直跳网格」，编辑里多选应用排序。未真机验选后有内容、点按直达。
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

- v3.26：修直跳网格选了 App 只显空白占位块+灰条（用户照片实证）——对照 hmatt1/ios-shortcut-launcher-widget 学方法：配置意图只 conform WidgetConfigurationIntent（去双 conformance）、title 改 static let、名称 String(localized: displayRepresentation.title) 取、placeholder/预览示例名渲染、timeline .never、去 promptsForUserConfiguration、视图 .unredacted()、格子橙色圆角图标+名称、新 kind PinWidgetDirectGridV326 清旧位（须删旧直跳网格重新添加再多选）。未真机验

- v3.27：修直跳网格示例10个上桌面（用户照片实证：没添加淘宝京东抖音微信支付宝小红书钉钉文件相机设置却全显示、点了不跳转）——定责 v3.26 placeholder 带示例名+视图 .unredacted() 取消遮罩，系统把 placeholder 当桌面真内容渲染；timeline .never 又不换真 entry，选了也不显示。修：placeholder 不带示例、去 .unredacted()、示例只留 snapshot isPreview 预览、timeline 改30分钟兜底、加 promptsForUserConfiguration 添加时先选、新 kind PinWidgetDirectGridV327 清旧位。桌面无选择显「长按选应用」，有选择只显所选逐格直达。未真机验

- v3.28：修直跳网格编辑页选了抖音桌面仍没图标（用户实证）——逐项 diff hmatt1/ios-shortcut-launcher-widget：①部署目标其主 App+扩展均 27.0，我们扩展二进制 minos14+AppIntents 弱链接、元数据却 deployment27/triple ios27 生成，编辑页能选（元数据被读）但配置传不进 timeline，是真因；②其 AppIntents 强链接，我们弱链接；③其无 promptsForUserConfiguration，我们有；④其 timeline .never，我们 30 分钟；⑤其 placeholder 带示例（靠系统遮罩），我们空 placeholder；⑥其单 Widget @main，我们 WidgetBundle 三款；⑦其意图多 preset/position 参数，我们只有 shortcuts 数组；⑧entitlements 两边都只有 App Group 一致。修：小组件扩展升部署 27 强链接 AppIntents 与元数据一致、去 prompts、timeline .never、新 kind PinWidgetDirectGridV328。URL 网格代码不动（iOS27 照常；16.5 桌面小组件不再加载，负一屏 Today 照旧，主 App 保持 14 可装）。未真机验

- v3.29：v3.28 桌面两直跳仍空白占位、图标网格正常。剩余 diff 主 App 部署 14 vs hmatt1 主 App+扩展均 27。主 App 升部署 27（clang target/actool/MinimumOSVersion），WidgetBundle 三款保留不丢图标网格（单 Widget 会丢可用款，先不走），新 kind PinWidgetDirectGridV329。代价：16.5 整包装不了主 App，Today 代码保留但随包不可装；主力机 27 不受影响。未真机验

## v3.30 build51
直跳去除（用户令，v3.29 仍不行）：删直跳网格+快捷直跳注册与意图代码（direct/ 整目录删），主 App 与扩展部署恢复 14，16.5 可装，桌面图标网格+负一屏 Today 照旧，只留图标网格。同步/转跳/UI/列数未动。未真机验。
