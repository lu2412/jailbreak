import AppIntents
import SwiftUI
import WidgetKit

// v3.31 逐格选直跳网格（学 sennnen/plain 的方法，MIT，只学结构不抄代码）：
// 配置意图里逐个声明「应用 1…应用 11」共 11 个可选 SystemShortcut? 参数，
// 不用数组参数（v3.24-v3.29 数组版选了不显示/空白）；小组件画面完全用
// 自家列表渲染（主 App 已添加动作的图标+名称，顺序跟主 App 一致），
// 按位置对位：第 N 格选了应用就叠 Button(intent: RunSystemShortcutIntent)
// 系统直达不闪主 App，没选的格回退 Link 走 pinwidget:// 主 App 转跳
// （plain 未选格走私有接口，我们不用）。
// 仍须用户长按编辑逐格选 App（如淘宝），只能直达 App 本身，
// 不能填 taobao:// 等 scheme 深链；第 N 格选的应用要和主 App 第 N 个
// 已添加动作对上，图标名称才对得上。
// 本文件编进已被系统认的 PinWidgetExtension（部署 14、@available iOS 27
// 守卫、AppIntents 弱链接）：单独 iOS 27 appex 自 v3.7 起从未在小组件库
// 出现（v3.25 用户照片实证），新网格不走单独 appex；旧单个「快捷直跳」
// appex 保留不动、与 URL 网格和本网格并存。元数据由 build-mac.sh 生成
// 进 PinWidgetExtension.appex（bundle id com.donk.pinwidget.widget），
// 构建时校验提取到本意图与 app1/app11 参数。
// 意图只在本扩展一份，主 App 不放第二份（hmatt1 实证第二份会破坏点按）。
// v3.32 修「新选择的没出现」（v3.31 真机实证：网格与 URL 网格同步正常，
// 但选的应用若位置超出已添加动作数，连格子都不渲染）：渲染格数取
// max(已添加动作数, 最高已选序号)，超出列表的已选格渲染通用格
// （灰底闪电+「应用N」）点按直达，未选的超出格留空位保位置对齐；
// 已选格右上角加绿色小圆点标记，与走转跳的格子分开。
// v3.33 透明背景（用户令参考 plain）：TransparentDirect.m 在扩展进程
// swizzle CHSWidgetDescriptor 编码、只把本网格的背景样式改透明，
// 本视图 containerBackground 改 Color.clear 配合；URL 网格白底不动。
// 字色按 showsWidgetContainerBackground 切：无背景（透明生效）时白字
// 加黑阴影压壁纸，有背景（回退/透明着色样式的玻璃层）时走主色。

@available(iOS 27.0, *)
struct DirectGridConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "直跳网格"
    static let description = IntentDescription("逐格选应用，点按直达")

    @Parameter(title: "应用 1") var app1: SystemShortcut?
    @Parameter(title: "应用 2") var app2: SystemShortcut?
    @Parameter(title: "应用 3") var app3: SystemShortcut?
    @Parameter(title: "应用 4") var app4: SystemShortcut?
    @Parameter(title: "应用 5") var app5: SystemShortcut?
    @Parameter(title: "应用 6") var app6: SystemShortcut?
    @Parameter(title: "应用 7") var app7: SystemShortcut?
    @Parameter(title: "应用 8") var app8: SystemShortcut?
    @Parameter(title: "应用 9") var app9: SystemShortcut?
    @Parameter(title: "应用 10") var app10: SystemShortcut?
    @Parameter(title: "应用 11") var app11: SystemShortcut?

    var direct: [SystemShortcut?] {
        [app1, app2, app3, app4, app5, app6, app7, app8, app9, app10, app11]
    }
}

@available(iOS 27.0, *)
struct DirectGridEntry: TimelineEntry {
    let date: Date
    let actions: [PinAction]
    let columns: Int
    let direct: [SystemShortcut?]
}

@available(iOS 27.0, *)
struct DirectGridProvider: AppIntentTimelineProvider {
    private func entry(_ configuration: DirectGridConfigurationIntent,
                       fetch: Bool) -> DirectGridEntry {
        let envelope = PinStore.loadEnvelope(fetch: fetch)
        var seen = Set<String>()
        let actions = (envelope?.actions ?? [])
            .filter { $0.inWidget != false }
            .map { action -> PinAction in
                var action = action
                if seen.contains(action.id) {
                    action.id = action.id + "-" + UUID().uuidString
                }
                seen.insert(action.id)
                return action
            }
        return DirectGridEntry(date: Date(), actions: actions,
                               columns: envelope?.cols ?? 5,
                               direct: configuration.direct)
    }

    func placeholder(in context: Context) -> DirectGridEntry {
        // 照 plain：占位也渲染自家列表真状态，不给灰骨架；
        // 占位拿不到配置选择，格子先走转跳，正式 timeline 再对位直跳。
        entry(DirectGridConfigurationIntent(), fetch: false)
    }

    func snapshot(for configuration: DirectGridConfigurationIntent,
                  in context: Context) async -> DirectGridEntry {
        entry(configuration, fetch: true)
    }

    func timeline(for configuration: DirectGridConfigurationIntent,
                  in context: Context) async -> Timeline<DirectGridEntry> {
        // 配置变了系统会重新要 timeline；10 分钟兜底跟随主 App 列表变化，
        // 与 URL 网格同节奏。
        Timeline(entries: [entry(configuration, fetch: true)],
                 policy: .after(Date().addingTimeInterval(600)))
    }
}

// 自带颜色解析，不依赖 Widget.swift 的 Color(hex:)：
// build-mac.sh 收割元数据时本文件只和 Shared.swift 一起进 SPM 包编译。
@available(iOS 27.0, *)
private func directGridColor(hex: String) -> Color {
    var value: UInt64 = 0
    Scanner(string: hex).scanHexInt64(&value)
    return Color(red: Double((value >> 16) & 0xff) / 255,
                 green: Double((value >> 8) & 0xff) / 255,
                 blue: Double(value & 0xff) / 255)
}

@available(iOS 27.0, *)
struct DirectGridCellView: View {
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let action: PinAction
    let iconSize: CGFloat
    var bound: Bool = false

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(directGridColor(hex: action.color))
                    .frame(width: iconSize, height: iconSize)
                if let base64 = action.icon,
                   let data = Data(base64Encoded: base64),
                   let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: iconSize, height: iconSize)
                        .cornerRadius(12).clipped()
                } else {
                    Image(systemName: action.symbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
            .frame(width: iconSize, height: iconSize)
            .overlay(alignment: .topTrailing) {
                if bound {
                    Circle().fill(Color.green)
                        .frame(width: 9, height: 9)
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                        .offset(x: 3, y: -3)
                }
            }
            Text(action.name)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(showsBackground ? .primary : .white)
                .shadow(color: showsBackground ? .clear
                        : .black.opacity(0.45), radius: 1)
                .lineLimit(1)
        }
        .frame(height: iconSize + 22)
        .contentShape(Rectangle())
    }
}

// 超出主 App 列表的已选格：系统不给所选应用图标/名称，
// 只能通用格占位，点按仍走 RunSystemShortcutIntent 直达。
@available(iOS 27.0, *)
struct DirectGridGenericCellView: View {
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let index: Int
    let iconSize: CGFloat

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray4))
                    .frame(width: iconSize, height: iconSize)
                Image(systemName: "bolt.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(width: iconSize, height: iconSize)
            .overlay(alignment: .topTrailing) {
                Circle().fill(Color.green)
                    .frame(width: 9, height: 9)
                    .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                    .offset(x: 3, y: -3)
            }
            Text("应用\(index + 1)")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(showsBackground ? .primary : .white)
                .shadow(color: showsBackground ? .clear
                        : .black.opacity(0.45), radius: 1)
                .lineLimit(1)
        }
        .frame(height: iconSize + 22)
        .contentShape(Rectangle())
    }
}

@available(iOS 27.0, *)
struct DirectGridWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let entry: DirectGridEntry

    private var columns: Int {
        family == .systemSmall ? 2 : entry.columns
    }
    private var limit: Int {
        // 逐格参数共 11 个，画面最多对位 11 格
        let byFamily = family == .systemSmall ? 4
            : (family == .systemMedium ? columns * 2 : columns * 4)
        return min(11, byFamily)
    }
    private var items: [PinAction] { Array(entry.actions.prefix(limit)) }
    // 渲染格数 = max(已添加动作数, 最高已选序号)，仍受尺寸上限截断
    private var cellCount: Int {
        let highest = entry.direct.enumerated()
            .filter { $0.element != nil }.map { $0.offset + 1 }.max() ?? 0
        return min(limit, max(items.count, highest))
    }

    private func jumpURL(_ action: PinAction) -> URL {
        var components = URLComponents()
        components.scheme = "pinwidget"
        components.host = "open"
        components.queryItems = [URLQueryItem(name: "u", value: action.url)]
        return components.url ?? URL(string: "pinwidget://open")!
    }

    @ViewBuilder
    private func cell(index: Int, icon: CGFloat) -> some View {
        let shortcut = entry.direct.indices.contains(index)
            ? entry.direct[index] : nil
        if index < items.count {
            let action = items[index]
            if let shortcut {
                Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
                    DirectGridCellView(action: action, iconSize: icon,
                                       bound: true)
                }
                .buttonStyle(.plain)
            } else {
                Link(destination: jumpURL(action)) {
                    DirectGridCellView(action: action, iconSize: icon)
                }
            }
        } else if let shortcut {
            Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
                DirectGridGenericCellView(index: index, iconSize: icon)
            }
            .buttonStyle(.plain)
        } else {
            // 未选的超出格不渲染，留空位保后面格子的位置对齐
            Color.clear.frame(height: icon + 22)
        }
    }

    var body: some View {
        let count = cellCount
        let columnCount = columns
        let rows: [[Int]] = stride(from: 0, to: count,
                                    by: columnCount).map { start in
            Array(start..<min(start + columnCount, count))
        }
        let content = GeometryReader { geo in
            let itemWidth = (geo.size.width
                - CGFloat(columnCount - 1) * 12) / CGFloat(columnCount)
            let icon = min(44, itemWidth - 8)
            Group {
                if count == 0 {
                    VStack(spacing: 6) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.orange)
                        Text("先在主 App 添加动作")
                            .font(.system(size: 11, weight: .bold,
                                          design: .rounded))
                            .foregroundColor(showsBackground ? .primary : .white)
                            .shadow(color: showsBackground ? .clear
                                    : .black.opacity(0.45), radius: 1)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 12) {
                        ForEach(Array(rows.enumerated()), id: \.offset) { pair in
                            HStack(spacing: 12) {
                                ForEach(pair.element, id: \.self) { index in
                                    cell(index: index, icon: icon)
                                        .frame(width: itemWidth)
                                        .id(index < items.count
                                            ? "\(items[index].id)-\(items[index].icon?.count ?? 0)-\(items[index].name)"
                                            : "generic-\(index)")
                                }
                                if pair.element.count < columnCount {
                                    ForEach(0..<(columnCount - pair.element.count),
                                            id: \.self) { _ in
                                        Color.clear.frame(width: itemWidth,
                                                          height: icon + 22)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: .top)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        .unredacted()
        // 照 plain：容器背景清掉，系统那层靠 TransparentDirect.m 改样式去掉
        return AnyView(content.containerBackground(Color.clear, for: .widget))
    }
}

@available(iOS 27.0, *)
struct DirectGridWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "PinWidgetDirectGridV331",
            intent: DirectGridConfigurationIntent.self,
            provider: DirectGridProvider()
        ) { entry in
            DirectGridWidgetView(entry: entry)
        }
        .configurationDisplayName("直跳网格")
        .description("逐格选应用，点按直达")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
