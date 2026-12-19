// v3.24 数组网格直跳（用户令试）：学 hmatt1/ios-shortcut-launcher-widget
// 方法不抄代码（MIT，出处见 README）：可选数组 [SystemShortcut]? 多选、
// entry 直接持 configuration、逐格 Button(RunSystemShortcutIntent)；
// 意图文件只在小组件扩展（v3.25 并入 PinWidgetExtension），主 App 无第二份。
// 新 kind PinWidgetDirectGridV324 防旧位死位；旧单个快捷直跳保留并存。
// 列数读 App Group 信封 columns 跟 pin_columns 同步，读不到默认五列。
import AppIntents
import Foundation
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
struct DirectWidgetConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "快捷直跳"
    static var description: IntentDescription { "直达所选应用" }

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
                    Text(String(localized: shortcut.displayRepresentation.title))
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
                Text("长按选应用")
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
        .description("直达所选应用")
        .supportedFamilies([.systemSmall, .systemMedium])
        .promptsForUserConfiguration()
    }
}


// MARK: - v3.24 数组网格直跳

@available(iOS 27.0, *)
struct DirectGridConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "直跳网格"
    static var description: IntentDescription { "多选应用，点按直达" }

    @Parameter(title: "应用")
    var shortcuts: [SystemShortcut]?
}

@available(iOS 27.0, *)
struct DirectGridEntry: TimelineEntry {
    let date: Date
    let configuration: DirectGridConfigurationIntent
    let columns: Int
    // v3.27：示例名只进 snapshot 预览（isPreview）；placeholder 不带
    // 示例（v3.26 placeholder 带示例名+.unredacted()，桌面把示例10个
    // 当真内容渲染、点了不跳转，用户照片实证）。真 timeline sample
    // 恒空：无选择显「长按选应用」，有选择只显所选逐格直达。
    var sample: [String] = []
}

@available(iOS 27.0, *)
func pinDirectColumns() -> Int {
    // 列数跟主 App pin_columns 同步：信封 columns（group defaults/容器文件）
    let group = "group.com.donk.pinwidget"
    var datas: [Data] = []
    if let d = UserDefaults(suiteName: group)?.data(forKey: "pin_actions_v2") { datas.append(d) }
    if let c = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
       let d = try? Data(contentsOf: c.appendingPathComponent("pin_actions_v2.json")) { datas.append(d) }
    for d in datas {
        if let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
           let n = (o["columns"] as? NSNumber)?.intValue, n > 0 {
            return min(6, max(3, n))
        }
    }
    return 5
}

@available(iOS 27.0, *)
struct DirectGridProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DirectGridEntry {
        // placeholder 会被系统当桌面初始渲染，绝不带示例名
        DirectGridEntry(date: Date(), configuration: DirectGridConfigurationIntent(), columns: 5)
    }
    func snapshot(for configuration: DirectGridConfigurationIntent, in context: Context) async -> DirectGridEntry {
        let sample = context.isPreview && (configuration.shortcuts ?? []).isEmpty
            ? ["淘宝", "京东", "抖音", "微信", "支付宝", "小红书", "钉钉", "文件", "相机", "设置"] : []
        return DirectGridEntry(date: Date(), configuration: configuration, columns: pinDirectColumns(), sample: sample)
    }
    func timeline(for configuration: DirectGridConfigurationIntent, in context: Context) async -> Timeline<DirectGridEntry> {
        // v3.27：.never 时桌面卡在 placeholder/预览快照不换真 entry
        // （示例上桌面、选了不显示），改 30 分钟兜底重拉，同单个直跳
        let entry = DirectGridEntry(date: Date(), configuration: configuration, columns: pinDirectColumns())
        return Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(1800)))
    }
}

@available(iOS 27.0, *)
struct DirectGridView: View {
    let entry: DirectGridEntry
    @Environment(\.widgetFamily) var family

    private var rows: Int { family == .systemLarge ? 4 : 2 }

    var body: some View {
        let list = Array((entry.configuration.shortcuts ?? []).prefix(entry.columns * rows))
        let names = entry.sample.isEmpty
            ? list.map { String(localized: $0.displayRepresentation.title) }
            : Array(entry.sample.prefix(entry.columns * rows))
        Group {
            if names.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.orange)
                    Text("长按选应用")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: entry.columns), spacing: 12) {
                    ForEach(Array(names.enumerated()), id: \.offset) { index, name in
                        if entry.sample.isEmpty, index < list.count {
                            Button(intent: RunSystemShortcutIntent(shortcut: list[index])) {
                                cell(name: name)
                            }
                            .buttonStyle(.plain)
                        } else {
                            cell(name: name)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .containerBackground(Color(.systemBackground), for: .widget)
    }

    private func cell(name: String) -> some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.orange)
                    .frame(width: 44, height: 44)
                Image(systemName: "bolt.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }
            Text(name.isEmpty ? "应用" : name)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.primary)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
    }
}

@available(iOS 27.0, *)
struct DirectGridWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "PinWidgetDirectGridV327",
            intent: DirectGridConfigurationIntent.self,
            provider: DirectGridProvider()
        ) { entry in
            DirectGridView(entry: entry)
        }
        .configurationDisplayName("直跳网格")
        .description("多选应用，点按直达")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .promptsForUserConfiguration()
    }
}

