# 快捷跳转 v1.9

照 Pin 样式的小组件 URL 跳转：主 App 编辑动作（名称/URL Scheme/图标/颜色），桌面小组件图标网格点按跳转。

- bundleId com.donk.pinwidget，小组件 com.donk.pinwidget.widget，App Group group.com.donk.pinwidget
- 未签名 IPA，自己证书签装；签名时带上 PinWidget.entitlements 的 App Group 才能同步编辑（被去掉时小组件显示默认 8 个动作，App 内会提示）
- 默认动作：微信/支付宝/扫一扫/淘宝/抖音/小红书/设置/相机
- 小组件小 4 个（2 列）、中 10 个（5 列）、大 20 个（5 列），图标 38pt
- 「快捷跳转」小组件点按走 Link 转跳 pinwidget://（自定义 scheme 深链，闪浅色页一下）；v1.6 新增 iOS 27「快捷直跳」小组件：RunSystemShortcutIntent 系统直跳不闪，长按编辑小组件亲自选 App/快捷指令（系统限制，主 App 列表不能自动同步、图标显示名称）；v1.7 修 iOS 27 SDK 强制 UIScene 生命周期（v1.6 启动闪退）
- 软件内显示版本 1.9
- 构建：GitHub Actions xcode-27 runner（iOS 27 SDK）跑 build-mac.sh，含 App Intents 元数据生成

- v1.8：后台快照改显示列表（去遮罩/空白根视图）；自定义图标改 36pt 圆角小图标+小组件预览网格（照启动器样式）；直跳小组件排第一并标注推荐，旧 URL 小组件标注会闪
- v1.9：修小组件实时刷新（WidgetCenter 是 Swift-only，旧 ObjC 运行时调用从没生效，改 Swift helper 编入主 App，保存即 reloadAllTimelines；App Group 未生效时状态行红字明示）；主 App 状态行查桌面实际小组件种类（旧 URL 会回主 App/直跳不闪一眼分清）；预览可编辑：下方列表点 + 添加到上方预览、长按预览拖动实时排序、编辑状态右上角 × 移除（inWidget 字段，旧数据兼容）
