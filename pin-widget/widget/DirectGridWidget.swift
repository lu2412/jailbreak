import AppIntents
import SwiftUI
import WidgetKit

// v3.31 逐格选直跳网格（学 sennnen/plain 的方法，MIT，只学结构不抄代码）：
// 配置意图里逐个声明「应用 1…应用 11」共 11 个可选 SystemShortcut? 参数，
// 不用数组参数（v3.24-v3.29 数组版选了不显示/空白）。
// v3.34 显示口径（用户 2026-12-22 令「直跳网格不跟 URL 同步，只显示
// 我选的应用」）：不再读主 App 信封/已添加动作列表，不渲染 URL 网格
// 那套图标；只渲染编辑里已选的应用槽位（app1…app11 非 nil 的），
// 按槽位顺序排格，点按 Button(intent: RunSystemShortcutIntent) 直达。
// 系统不给所选应用的图标和名称，格子只能通用样式（圆角格+闪电+
// 「应用N」，N=槽位号）；一个都没选时显示「长按编辑，选应用」占位。
// 显示的格子全是直跳，绿点标记去掉（没选/绑不上时直接是占位文案，
// 本身就是诊断信号，不再靠绿点分清）。
// 本文件编进 PinWidgetExtension（v3.34 起 appex 整体部署 27、
// AppIntents 强链接、Swift 5 语言模式，照 plain 对齐修配置绑不上）。
// v3.35 全面删除 URL 小组件（用户令，疑与直跳冲突）：本扩展只剩
// 直跳网格一个小组件，与 plain 单 widget 形态一致，@main bundle
// 也在本文件；旧单个「快捷直跳」appex 与 Today 保留不动。
// 配置存放核查（用户疑「没写入设置、设置里是 URL 的」）：plain 的
// LauncherConfig 也只定义在 Widgets 扩展一份、主 App 无 intent 无
// 元数据，编辑保存的选择由系统按小组件实例存、运行时经 provider
// 的 configuration 参数送进扩展，不写主 App 设置。所以主 App 纯
// ObjC、intent 只在扩展不是配置送不到的原因，v3.35 不给主 App
// 加 intent/元数据；对齐的是单 widget 形态与 intent 不带
// @available（plain 原形，部署目标已是 27）。
// 元数据由 build-mac.sh 生成进 PinWidgetExtension.appex
// （bundle id com.donk.pinwidget.widget），构建时校验提取到本意图与
// app1/app11 参数。意图只在本扩展一份，主 App 不放第二份。
// v3.33 透明背景（用户令参考 plain）：TransparentDirect.m 在扩展进程
// swizzle CHSWidgetDescriptor 编码把背景样式改透明（v3.35 起扩展
// 只剩本网格，无差别全透明照 plain），本视图 containerBackground
// 改 Color.clear 配合。
// 字色按 showsWidgetContainerBackground 切：无背景（透明生效）时白字
// 加黑阴影压壁纸，有背景（回退/透明着色样式的玻璃层）时走主色。

struct DirectGridConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "直跳网格"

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

struct DirectGridEntry: TimelineEntry {
    let date: Date
    let direct: [SystemShortcut?]
}

struct DirectGridProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DirectGridEntry {
        // 占位拿不到配置选择，显示「长按编辑，选应用」，不给灰骨架
        DirectGridEntry(date: Date(),
                        direct: DirectGridConfigurationIntent().direct)
    }

    func snapshot(for configuration: DirectGridConfigurationIntent,
                  in context: Context) async -> DirectGridEntry {
        DirectGridEntry(date: Date(), direct: configuration.direct)
    }

    func timeline(for configuration: DirectGridConfigurationIntent,
                  in context: Context) async -> Timeline<DirectGridEntry> {
        // 配置变了系统会重新要 timeline；10 分钟兜底重渲染
        Timeline(entries: [DirectGridEntry(date: Date(),
                                           direct: configuration.direct)],
                 policy: .after(Date().addingTimeInterval(600)))
    }
}

// 已选槽位通用格：系统不给所选应用图标/名称，只能闪电+「应用N」
// （N=槽位号，方便对上编辑里的应用 N），点按直达所选应用。
struct DirectGridCellView: View {
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let slot: Int
    let iconSize: CGFloat

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray4).opacity(0.9))
                    .frame(width: iconSize, height: iconSize)
                Image(systemName: "bolt.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(width: iconSize, height: iconSize)
            Text("应用\(slot + 1)")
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

struct DirectGridWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let entry: DirectGridEntry

    private var columns: Int { family == .systemSmall ? 2 : 5 }
    private var limit: Int {
        // 逐格参数共 11 个，画面最多显示 11 格
        let byFamily = family == .systemSmall ? 4
            : (family == .systemMedium ? columns * 2 : columns * 4)
        return min(11, byFamily)
    }
    // 只显示已选槽位，按槽位顺序排；没选的槽位不占格
    private var selected: [(slot: Int, shortcut: SystemShortcut)] {
        Array(entry.direct.enumerated()
            .compactMap { pair in
                pair.element.map { (slot: pair.offset, shortcut: $0) }
            }
            .prefix(limit))
    }

    var body: some View {
        let items = selected
        let columnCount = columns
        let rows = stride(from: 0, to: items.count,
                          by: columnCount).map { start in
            Array(items[start..<min(start + columnCount, items.count)])
        }
        let content = GeometryReader { geo in
            let itemWidth = (geo.size.width
                - CGFloat(columnCount - 1) * 12) / CGFloat(columnCount)
            let icon = min(44, itemWidth - 8)
            Group {
                if items.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.orange)
                        Text("长按编辑，选应用")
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
                                ForEach(pair.element, id: \.slot) { item in
                                    Button(intent: RunSystemShortcutIntent(
                                        shortcut: item.shortcut)) {
                                        DirectGridCellView(slot: item.slot,
                                                           iconSize: icon)
                                    }
                                    .buttonStyle(.plain)
                                    .frame(width: itemWidth)
                                    .id("slot-\(item.slot)-direct")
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

@main
struct PinWidgetBundle: WidgetBundle {
    var body: some Widget { DirectGridWidget() }
}
