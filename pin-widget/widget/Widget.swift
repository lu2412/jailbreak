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

struct CellView: View {
    let a: PinAction
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: a.symbol)
                .font(.system(size: 20))
                .foregroundColor(Color.white)
                .frame(width: 44, height: 44)
                .background(Color(hex: a.color))
                .cornerRadius(12)
            Text(a.name).font(.system(size: 11)).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

struct RowView: View {
    let items: [PinAction]
    var body: some View {
        HStack(spacing: 8) {
            ForEach(items) { (a: PinAction) in
                if let u = URL(string: a.url), u.scheme != nil {
                    Link(destination: u) { CellView(a: a) }
                } else {
                    CellView(a: a)
                }
            }
        }
    }
}

struct PinWidgetView: View {
    @Environment(\.widgetFamily) var family: WidgetFamily
    let entry: Entry
    var body: some View {
        let cols: Int = family == .systemSmall ? 2 : 4
        let limit: Int = family == .systemSmall ? 4 : (family == .systemMedium ? 8 : 12)
        let items: [PinAction] = Array(entry.actions.prefix(limit))
        let rows: [[PinAction]] = stride(from: 0, to: items.count, by: cols).map {
            Array(items[$0..<min($0 + cols, items.count)])
        }
        let content = VStack(spacing: 10) {
            ForEach(Array(rows.enumerated()), id: \.offset) { pair in
                RowView(items: pair.element)
            }
        }
        .padding(12)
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
        .configurationDisplayName("Pin跳转")
        .description("点图标按 URL 跳转 App")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
