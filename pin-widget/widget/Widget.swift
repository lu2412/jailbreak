import WidgetKit
import SwiftUI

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
        let content = VStack(spacing: 12) {
            ForEach(Array(rows.enumerated()), id: \.offset) { pair in
                RowView(items: pair.element, cols: cols)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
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
