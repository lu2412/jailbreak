import WidgetKit
import SwiftUI
import AppIntents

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

// v1.2：点按改 AppIntent 后台执行，不再经主 App 转跳（不闪主 App）。
// https 走系统 OpenURLIntent（iOS 18+）；自定义 scheme 系统文档只认 universal link，
// perform 里动态调 LSApplicationWorkspace 直接开目标 App（自签自用，非上架包）。
@available(iOS 17.0, *)
struct OpenTargetIntent: AppIntent {
    static var title: LocalizedStringResource = "打开目标"
    static var isDiscoverable: Bool = false
    static var openAppWhenRun: Bool = false
    @Parameter(title: "URL") var target: String
    init() { target = "" }
    init(target: String) { self.target = target }
    func perform() async throws -> some IntentResult {
        if let u = URL(string: target) { _ = Self.openViaWorkspace(u) }
        return .result()
    }
    static func openViaWorkspace(_ u: URL) -> Bool {
        guard let cls = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type else { return false }
        let wsSel = NSSelectorFromString("defaultWorkspace")
        guard cls.responds(to: wsSel),
              let ws = cls.perform(wsSel)?.takeUnretainedValue() as? NSObject else { return false }
        typealias OpenFn = @convention(c) (AnyObject, Selector, NSURL) -> Bool
        let sel = NSSelectorFromString("openURL:")
        if ws.responds(to: sel) {
            let fn = unsafeBitCast(ws.method(for: sel), to: OpenFn.self)
            if fn(ws, sel, u as NSURL) { return true }
        }
        typealias OpenOptFn = @convention(c) (AnyObject, Selector, NSURL, NSDictionary?) -> Bool
        for name in ["openSensitiveURL:withOptions:", "openURL:withOptions:"] {
            let s2 = NSSelectorFromString(name)
            if ws.responds(to: s2) {
                let fn = unsafeBitCast(ws.method(for: s2), to: OpenOptFn.self)
                if fn(ws, s2, u as NSURL, nil) { return true }
            }
        }
        return false
    }
}

struct CellView: View {
    let a: PinAction
    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: a.symbol)
                .font(.system(size: 16))
                .foregroundColor(Color.white)
                .frame(width: 34, height: 34)
                .background(Color(hex: a.color))
                .cornerRadius(9)
            Text(a.name).font(.system(size: 10)).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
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
        HStack(spacing: 6) {
            ForEach(items) { (a: PinAction) in
                if #available(iOS 18.0, *), let u = URL(string: a.url),
                   u.scheme == "https" || u.scheme == "http" {
                    Button(intent: OpenURLIntent(u)) { CellView(a: a) }
                        .buttonStyle(.plain)
                } else if #available(iOS 17.0, *) {
                    Button(intent: OpenTargetIntent(target: a.url)) { CellView(a: a) }
                        .buttonStyle(.plain)
                } else if let u = jumpURL(a) {
                    // iOS 17 以下没有交互式小组件，退回旧 Link 转跳（会闪主 App）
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
        let content = VStack(spacing: 8) {
            ForEach(Array(rows.enumerated()), id: \.offset) { pair in
                RowView(items: pair.element, cols: cols)
            }
        }
        .padding(10)
        if #available(iOS 17.0, *) {
            content.containerBackground(.fill.tertiary, for: .widget)
        } else {
            content
        }
    }
}

extension Color {
    init(hex: String) {
        var v: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xff) / 255,
                  green: Double((v >> 8) & 0xff) / 255,
                  blue: Double(v & 0xff) / 255)
    }
}

@main
struct PinWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinWidget", provider: Provider()) { (entry: Entry) in
            PinWidgetView(entry: entry)
        }
        .configurationDisplayName("快捷跳转")
        .description("点图标按 URL 跳转 App")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
