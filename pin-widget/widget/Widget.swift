import WidgetKit
import SwiftUI
import AppIntents

// Corner Nook Token 镜像（真源 src/DesignTokens.h + 根 DESIGN.md，改值两边同步）
enum CN {
    static let canvas = Color(light: 0xECEEF2, dark: 0x0F1114)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1B1E23)
    static let ink = Color(light: 0x15171C, dark: 0xF3F4F6)
    static let secondary = Color(light: 0x6A6F7A, dark: 0x9499A3)
    static let accent = Color(light: 0xFF5533, dark: 0xFF6A4A) // 番茄：只给直跳/你的动作
}

struct Entry: TimelineEntry {
    let date: Date
    let actions: [PinAction]
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: Date(), actions: PinStore.defaults) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: Date(), actions: PinStore.load()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let entry = Entry(date: Date(), actions: PinStore.load())
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(900))))
    }
}

// v1.4：AppIntent/OpenURLIntent 自定义 scheme 真机实证被拦（点按没反应），
// 回 Link 转跳 pinwidget://open?u=<目标>，主 App 透明无界面立即转跳，闪一下最小化。
struct CellView: View {
    let a: PinAction
    var body: some View {
        VStack(spacing: 3) {
            if let b64 = a.icon, let d = Data(base64Encoded: b64), let ui = UIImage(data: d) {
                Image(uiImage: ui).resizable().scaledToFill()
                    .frame(width: 38, height: 38).cornerRadius(11).clipped()
            } else {
                Image(systemName: a.symbol)
                    .font(.system(size: 16))
                    .foregroundColor(Color.white)
                    .frame(width: 38, height: 38)
                    .background(Color(hex: a.color))
                    .cornerRadius(11)
            }
            Text(a.name).font(.system(size: 10, weight: .bold, design: .rounded)).foregroundColor(CN.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle()) // 整格可点，点间隙回主 App 是系统默认（v2.0 撑满命中区）
    }
}

struct RowView: View {
    let items: [PinAction]
    let cols: Int
    // 小组件 Link 的 URL 系统是交给主 App 的，不能直接塞外 App 的 scheme：
    // 跳自家 pinwidget://open?u=<编码后的目标>，主 App 收到再转跳
    func jumpURL(_ a: PinAction) -> URL? {
        var c = URLComponents()
        c.scheme = "pinwidget"
        c.host = "open"
        c.queryItems = [URLQueryItem(name: "u", value: a.url)]
        return c.url
    }
    var body: some View {
        HStack(spacing: 12) {
            ForEach(items) { (a: PinAction) in
                if let u = jumpURL(a) {
                    Link(destination: u) { CellView(a: a) }
                } else {
                    CellView(a: a)
                }
            }
            if items.count < cols {
                ForEach(0..<(cols - items.count), id: \.self) { _ in
                    Color.clear.frame(maxWidth: .infinity)
                }
            }
        }
    }
}

struct PinWidgetView: View {
    @Environment(\.widgetFamily) var family: WidgetFamily
    let entry: Entry
    var body: some View {
        let cols: Int = family == .systemSmall ? 2 : 5
        let limit: Int = family == .systemSmall ? 4 : (family == .systemMedium ? 10 : 20)
        let items: [PinAction] = Array(entry.actions.prefix(limit))
        let rows: [[PinAction]] = stride(from: 0, to: items.count, by: cols).map {
            Array(items[$0..<min($0 + cols, items.count)])
        }
        let content = Group {
            if items.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "plus.circle").font(.system(size: 20))
                    Text("打开 App，点 + 添加到小组件").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(CN.ink)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 12) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { pair in
                        RowView(items: pair.element, cols: cols)
                    }
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        if #available(iOS 17.0, *) {
            content.containerBackground(CN.canvas, for: .widget)
        } else {
            content
        }
    }
}

extension Color {
    init(light: UInt64, dark: UInt64) {
        // Color(uiColor:) 是 iOS 15 API，部署目标 14 须守卫；14 回退浅色值
        if #available(iOS 15.0, *) {
            self.init(uiColor: UIColor { t in
                let v = t.userInterfaceStyle == .dark ? dark : light
                return UIColor(red: Double((v >> 16) & 0xff) / 255,
                               green: Double((v >> 8) & 0xff) / 255,
                               blue: Double(v & 0xff) / 255, alpha: 1)
            })
        } else {
            self.init(red: Double((light >> 16) & 0xff) / 255,
                      green: Double((light >> 8) & 0xff) / 255,
                      blue: Double(light & 0xff) / 255)
        }
    }
    init(hex: String) {
        var v: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xff) / 255,
                  green: Double((v >> 8) & 0xff) / 255,
                  blue: Double(v & 0xff) / 255)
    }
}

struct PinWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinWidget", provider: Provider()) { (entry: Entry) in
            PinWidgetView(entry: entry)
        }
        .configurationDisplayName("快捷跳转（URL转跳·会闪）")
        .description("点图标按 URL 跳转 App")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// v1.6：iOS 27 新 API RunSystemShortcutIntent，同类（Launcher Quick Widget /
// Plain Launcher）不闪直跳就是它。SystemShortcut 不能程序构造：用户长按
// 小组件「编辑小组件」亲自选 App/快捷指令，系统直跳不经过主 App。
// 原 URL 小组件保留给自定义 scheme 深链和低版本（保留全部原有功能）。
// 画廊预览无法伪造 SystemShortcut，空状态即预览样式。
@available(iOS 27.0, *)
struct DirectWidgetConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "快捷直跳" }
    static var description: IntentDescription {
        IntentDescription("点图标直接打开 App，不闪主 App（iOS 27）")
    }
    @Parameter(title: "应用和快捷指令", default: [])
    var shortcuts: [SystemShortcut]
    init() {}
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
        Timeline(entries: [DirectEntry(date: Date(), configuration: configuration)], policy: .never)
    }
}

@available(iOS 27.0, *)
extension SystemShortcut {
    // displayRepresentation.title 是 LocalizedStringResource（无 lowercased），
    // 先解析成 String 再比对/显示
    var titleString: String { String(localized: displayRepresentation.title) }
    var titleKey: String { titleString.lowercased().trimmingCharacters(in: .whitespaces) }
}

@available(iOS 27.0, *)
struct DirectCellView: View {
    let shortcut: SystemShortcut
    let color: String
    // App 内同名动作（用户追加：图标参考 App 内自定义图标）
    var matched: PinAction? = nil
    var body: some View {
        VStack(spacing: 3) {
            if let a = matched, let b64 = a.icon, let d = Data(base64Encoded: b64), let ui = UIImage(data: d) {
                Image(uiImage: ui).resizable().scaledToFill()
                    .frame(width: 38, height: 38).cornerRadius(11).clipped()
            } else if let a = matched {
                Image(systemName: a.symbol)
                    .font(.system(size: 16))
                    .foregroundColor(Color.white)
                    .frame(width: 38, height: 38)
                    .background(Color(hex: a.color))
                    .cornerRadius(11)
            } else {
                Text(shortcut.titleString)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Color.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .padding(.horizontal, 2)
                    .frame(width: 38, height: 38)
                    .background(Color(hex: color))
                    .cornerRadius(11)
            }
            Text(shortcut.titleString)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(CN.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle()) // 整格可点（同上）
    }
}

@available(iOS 27.0, *)
struct DirectWidgetView: View {
    @Environment(\.widgetFamily) var family: WidgetFamily
    let entry: DirectEntry
    static let palette: [String] = ["07C160", "1677FF", "FF5000", "FE2C55", "8E8E93", "5856D6", "FF9500", "00A6A6"]

    private var cols: Int { family == .systemSmall ? 2 : 5 }
    private var limit: Int { family == .systemSmall ? 4 : (family == .systemMedium ? 10 : 20) }
    private var appActions: [PinAction] { PinStore.loadAll() }

    // 展示顺序按 App 内排序（同名动作在 App 里的位置），图标参考 App 内
    // 自定义图标/符号色；App 里没有同名的排后面保原序。跳转仍是
    // RunSystemShortcutIntent 直跳，排序/图标只是展示层。
    private var items: [SystemShortcut] {
        let actions: [PinAction] = appActions
        func appIndex(_ sc: SystemShortcut) -> Int {
            let key: String = sc.titleKey
            let idx: Int? = actions.firstIndex { (a: PinAction) -> Bool in
                a.name.lowercased().trimmingCharacters(in: .whitespaces) == key
            }
            return idx ?? Int.max
        }
        let enumerated: [(offset: Int, element: SystemShortcut)] =
            Array(entry.configuration.shortcuts.enumerated())
        let sorted: [(offset: Int, element: SystemShortcut)] = enumerated.sorted {
            (x: (offset: Int, element: SystemShortcut),
             y: (offset: Int, element: SystemShortcut)) -> Bool in
            let a: Int = appIndex(x.element)
            let b: Int = appIndex(y.element)
            return a != b ? a < b : x.offset < y.offset
        }
        let ordered: [SystemShortcut] = sorted.map { $0.element }
        return Array(ordered.prefix(limit))
    }

    private var rows: [[(offset: Int, element: SystemShortcut)]] {
        let list: [SystemShortcut] = items
        let enumerated: [(offset: Int, element: SystemShortcut)] = Array(list.enumerated())
        var result: [[(offset: Int, element: SystemShortcut)]] = []
        var i: Int = 0
        while i < enumerated.count {
            result.append(Array(enumerated[i..<min(i + cols, enumerated.count)]))
            i += cols
        }
        return result
    }

    private func matched(for sc: SystemShortcut) -> PinAction? {
        let key: String = sc.titleKey
        return appActions.first { (a: PinAction) -> Bool in
            a.name.lowercased().trimmingCharacters(in: .whitespaces) == key
        }
    }

    var body: some View {
        let list: [SystemShortcut] = items
        let rowList: [[(offset: Int, element: SystemShortcut)]] = rows
        let colCount: Int = cols
        let content = Group {
            if list.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "bolt.fill").font(.system(size: 20)).foregroundColor(CN.accent)
                    Text("长按编辑小组件，添加应用").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(CN.ink)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 12) {
                    ForEach(Array(rowList.enumerated()), id: \.offset) { pair in
                        HStack(spacing: 12) {
                            ForEach(pair.element, id: \.offset) { item in
                                Button(intent: RunSystemShortcutIntent(shortcut: item.element)) {
                                    DirectCellView(shortcut: item.element,
                                                   color: Self.palette[item.offset % Self.palette.count],
                                                   matched: matched(for: item.element))
                                }
                                .buttonStyle(.plain)
                            }
                            if pair.element.count < colCount {
                                ForEach(0..<(colCount - pair.element.count), id: \.self) { _ in
                                    Color.clear.frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        return content.containerBackground(CN.canvas, for: .widget)
    }
}

@available(iOS 27.0, *)
struct DirectWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PinWidgetDirect",
                               intent: DirectWidgetConfigurationIntent.self,
                               provider: DirectProvider()) { entry in
            DirectWidgetView(entry: entry)
        }
        .configurationDisplayName("快捷直跳（推荐·不闪）")
        .description("iOS 27 直跳不闪：长按编辑小组件选 App/快捷指令")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct PinWidgetBundle: WidgetBundle {
    var body: some Widget {
        // v1.8：直跳排第一，添加小组件时默认先看到不闪的那个；
        // 用户桌面旧的「快捷跳转」仍会回 App 转跳，需删掉换直跳
        if #available(iOS 27.0, *) {
            DirectWidget()
        }
        PinWidget()
    }
}
