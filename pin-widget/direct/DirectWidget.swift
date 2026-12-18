import AppIntents
import SwiftUI
import WidgetKit

// v3.12 修 v3.11 编译失败 shortcut 参数必须可选：WidgetConfigurationIntent
// 参数改 SystemShortcut? 可选，视图 if let 解包后原样透传给
// RunSystemShortcutIntent（不抽值存储）；未选时显示长按编辑提示。
// v3.9 修 v3.8 编译失败 AppIntent unresolved：import 顺序 AppIntents 居首、
// 全部类型显式 @available(iOS 27.0, *)、配置意图显式 AppIntent+WidgetConfigurationIntent
// 双 conformance（不靠协议继承推断）；build-mac.sh 显式 -framework AppIntents
// 链接、SPM 包 linkerSettings 声明三框架、部署目标 27 写死。
// v3.8 再攻 iOS 27 直跳（用户令「想想办法」）：桌面直达淘宝不经主 App。
// 前四版（v2.7-v3.1）失败形态全与官方示例不同：数组参数、20 个可选槽位、
// 把 SystemShortcut 抽进自有 entry 数组、与 URL 小组件同 appex 部署 14。
// 这版照官方 RunSystemShortcutIntent 示例原样：
// - 单独一个 iOS 27 appex（部署目标 27，URL 网格 appex 保持 14 不受影响）
// - 配置意图单个可选 @Parameter SystemShortcut?（编译器要求可选，非数组）
// - entry 直接持 configuration，视图直接用 entry.configuration.shortcut，
//   不抽值、不存自有属性（SystemShortcut 是不透明系统值，只能原样透传）
// - promptsForUserConfiguration：添加时系统先让用户选应用（如淘宝）
// 一个小组件实例直达一个应用；要多个就添加多个实例各选各的。
// 元数据由 build-mac.sh 用 appintentsmetadataprocessor 生成进本 appex
// （带 --bundle-identifier 与部署目标 27），构建时校验提取到 shortcut 参数。

@available(iOS 27.0, *)
struct DirectWidgetConfigurationIntent: AppIntent, WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "快捷直跳" }
    static var description: IntentDescription { "点按直达所选应用，不回主 App" }

    @Parameter(title: "应用")
    var shortcut: SystemShortcut?
}

@available(iOS 27.0, *)
struct DirectEntry: TimelineEntry {
    let date: Date
    let configuration: DirectWidgetConfigurationIntent
}

@available(iOS 27.0, *)
struct DirectProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DirectEntry {
        DirectEntry(date: Date(), configuration: DirectWidgetConfigurationIntent())
    }
    func snapshot(for configuration: DirectWidgetConfigurationIntent, in context: Context) async -> DirectEntry {
        DirectEntry(date: Date(), configuration: configuration)
    }
    func timeline(for configuration: DirectWidgetConfigurationIntent, in context: Context) async -> Timeline<DirectEntry> {
        // 配置变了系统会重新要 timeline；30 分钟兜底重渲染，
        // 对冲 iOS 27 直跳后整块按钮卡死的已知问题
        let entry = DirectEntry(date: Date(), configuration: configuration)
        return Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(1800)))
    }
}

@available(iOS 27.0, *)
struct DirectWidgetView: View {
    let entry: DirectEntry

    var body: some View {
        if let shortcut = entry.configuration.shortcut {
            Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
                VStack(spacing: 8) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.orange)
                    Text(shortcut.displayRepresentation.title)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .containerBackground(Color(.systemBackground), for: .widget)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(.orange)
                Text("长按编辑选择应用")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .containerBackground(Color(.systemBackground), for: .widget)
        }
    }
}

@available(iOS 27.0, *)
struct DirectWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "PinWidgetDirectV37",
            intent: DirectWidgetConfigurationIntent.self,
            provider: DirectProvider()
        ) { entry in
            DirectWidgetView(entry: entry)
        }
        .configurationDisplayName("快捷直跳")
        .description("长按编辑选淘宝等应用，点按直达不回主 App（iOS 27）")
        .supportedFamilies([.systemSmall, .systemMedium])
        .promptsForUserConfiguration()
    }
}

@available(iOS 27.0, *)
@main
struct PinDirectBundle: WidgetBundle {
    var body: some Widget {
        DirectWidget()
    }
}
