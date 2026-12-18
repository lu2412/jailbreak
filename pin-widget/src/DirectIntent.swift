import AppIntents

// v3.1 深学定责（GitHub 实证 + 官方示例）：
// - 官方示例与 GitHub 上真实 Swift 用例（Trakt、AIUM）全是单个可选
//   SystemShortcut? 参数；[SystemShortcut] 数组无任何实证，Scripting
//   的列表是闭源实现、名称不暴露，不能照搬。v2.8/v3.0 数组选了传不进。
// - 配置意图在实证项目里只编进小组件扩展、元数据只放扩展一份；
//   v3.0 双编+主 App 复制扩展元数据（模块名对不上主 App 二进制）
//   反而可能让系统解析错位，v3.1 撤回，只放扩展。
// - 扩展部署目标由 14 升 27：意图本身 iOS 27，旧部署目标下元数据
//   availability 与二进制部署目标错位，疑似系统不回填选择。
// 逐格单选槽位（每格都是实证形状），未选不显示。
@available(iOS 27.0, *)
struct DirectWidgetConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "快捷直跳" }
    static var description: IntentDescription {
        IntentDescription("点图标直接打开 App，不闪主 App（iOS 27）")
    }
    @Parameter(title: "应用 1") var slot1: SystemShortcut?
    @Parameter(title: "应用 2") var slot2: SystemShortcut?
    @Parameter(title: "应用 3") var slot3: SystemShortcut?
    @Parameter(title: "应用 4") var slot4: SystemShortcut?
    @Parameter(title: "应用 5") var slot5: SystemShortcut?
    @Parameter(title: "应用 6") var slot6: SystemShortcut?
    @Parameter(title: "应用 7") var slot7: SystemShortcut?
    @Parameter(title: "应用 8") var slot8: SystemShortcut?
    @Parameter(title: "应用 9") var slot9: SystemShortcut?
    @Parameter(title: "应用 10") var slot10: SystemShortcut?
    @Parameter(title: "应用 11") var slot11: SystemShortcut?
    @Parameter(title: "应用 12") var slot12: SystemShortcut?
    @Parameter(title: "应用 13") var slot13: SystemShortcut?
    @Parameter(title: "应用 14") var slot14: SystemShortcut?
    @Parameter(title: "应用 15") var slot15: SystemShortcut?
    @Parameter(title: "应用 16") var slot16: SystemShortcut?
    @Parameter(title: "应用 17") var slot17: SystemShortcut?
    @Parameter(title: "应用 18") var slot18: SystemShortcut?
    @Parameter(title: "应用 19") var slot19: SystemShortcut?
    @Parameter(title: "应用 20") var slot20: SystemShortcut?
    var selected: [SystemShortcut] { [slot1, slot2, slot3, slot4, slot5, slot6, slot7, slot8, slot9, slot10, slot11, slot12, slot13, slot14, slot15, slot16, slot17, slot18, slot19, slot20] .compactMap { $0 } }
    init() {}
}

// 旧位兼容独立意图类型：两 kind 共用同一意图类型也是未实证变量，拆开。
@available(iOS 27.0, *)
struct LegacyWidgetConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "快捷直跳（旧位兼容）" }
    static var description: IntentDescription {
        IntentDescription("点图标直接打开 App，不闪主 App（iOS 27）")
    }
    @Parameter(title: "应用 1") var slot1: SystemShortcut?
    @Parameter(title: "应用 2") var slot2: SystemShortcut?
    @Parameter(title: "应用 3") var slot3: SystemShortcut?
    @Parameter(title: "应用 4") var slot4: SystemShortcut?
    @Parameter(title: "应用 5") var slot5: SystemShortcut?
    @Parameter(title: "应用 6") var slot6: SystemShortcut?
    @Parameter(title: "应用 7") var slot7: SystemShortcut?
    @Parameter(title: "应用 8") var slot8: SystemShortcut?
    @Parameter(title: "应用 9") var slot9: SystemShortcut?
    @Parameter(title: "应用 10") var slot10: SystemShortcut?
    @Parameter(title: "应用 11") var slot11: SystemShortcut?
    @Parameter(title: "应用 12") var slot12: SystemShortcut?
    @Parameter(title: "应用 13") var slot13: SystemShortcut?
    @Parameter(title: "应用 14") var slot14: SystemShortcut?
    @Parameter(title: "应用 15") var slot15: SystemShortcut?
    @Parameter(title: "应用 16") var slot16: SystemShortcut?
    @Parameter(title: "应用 17") var slot17: SystemShortcut?
    @Parameter(title: "应用 18") var slot18: SystemShortcut?
    @Parameter(title: "应用 19") var slot19: SystemShortcut?
    @Parameter(title: "应用 20") var slot20: SystemShortcut?
    var selected: [SystemShortcut] { [slot1, slot2, slot3, slot4, slot5, slot6, slot7, slot8, slot9, slot10, slot11, slot12, slot13, slot14, slot15, slot16, slot17, slot18, slot19, slot20] .compactMap { $0 } }
    init() {}
}
