import AppIntents

// v3.0 定责：v2.8 数组 / v2.9 固定槽位编辑页都能选，小组件却一直空
// （白底中间小粉块+灰条=空状态）。两版共同点不是参数形状，而是配置
// 意图只编进小组件扩展、Metadata.appintents 只放扩展一份——系统从
// 元数据解析意图（flowflow 实证：缺主 App 那份，点按/解析被静默拒绝），
// Xcode 构建时意图文件是主 App+扩展双 target 成员、两边各一份元数据。
// v3.0 照此：本文件同时编进主 App 与扩展，元数据两边各放一份；
// 参数回 Scripting 路线：可编辑列表（加/删/排序），个数不限。
// WidgetConfigurationIntent 参数须可选，数组用 [SystemShortcut]?。
@available(iOS 27.0, *)
struct DirectWidgetConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "快捷直跳" }
    static var description: IntentDescription {
        IntentDescription("点图标直接打开 App，不闪主 App（iOS 27）")
    }
    @Parameter(title: "应用和快捷指令") var shortcuts: [SystemShortcut]?
    var selected: [SystemShortcut] { shortcuts ?? [] }
    init() {}
}
