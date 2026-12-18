# 快捷跳转 v1.5

照 Pin 样式的小组件 URL 跳转：主 App 编辑动作（名称/URL Scheme/图标/颜色），桌面小组件图标网格点按跳转。

- bundleId com.donk.pinwidget，小组件 com.donk.pinwidget.widget，App Group group.com.donk.pinwidget
- 未签名 IPA，自己证书签装；签名时带上 PinWidget.entitlements 的 App Group 才能同步编辑（被去掉时小组件显示默认 8 个动作，App 内会提示）
- 默认动作：微信/支付宝/扫一扫/淘宝/抖音/小红书/设置/相机
- 小组件小 4 个（2 列）、中 10 个（5 列）、大 20 个（5 列），图标 38pt
- 点按走 Link 转跳 pinwidget://（AppIntent/OpenURLIntent 自定义 scheme 真机实证被拦）；v1.5 启动图/窗口/遮罩统一浅色（透明窗 v1.4 真机黑一下），不等 active 立刻转跳、失败补开一次
- 软件内显示版本 1.5
- 构建：Swift 6.1 Linux 工具链交叉编译 iPhoneOS 18.5 SDK，./build.sh
