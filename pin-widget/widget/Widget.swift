import WidgetKit
import SwiftUI
#if canImport(AppIntents)
import AppIntents
#endif

// v3.2 恢复最开始那样（v1/v2.6 路线）：URL 小组件五列图标网格，
// 直跳（RunSystemShortcutIntent）整段删除——v2.7-v3.1 直跳四版
// 选了应用小组件始终无内容，用户令恢复。
// 数据走 App Group 同步主 App 动作列表（PinStore.load，只含已添加），
// 点按 Link 跳 pinwidget://open?u=<目标>，主 App 解出立即转跳
// （闪一下浅色页，系统限制，最开始就是这样）。
// kind 用回最初的 "PinWidget"：桌面/负一屏已放的旧位原地变回
// URL 网格，不用删了重加；v3.1 的 PinWidgetDirectV31 旧位删掉重加。

enum CN {
    static let canvas = Color(light: 0xECEEF2, dark: 0x0F1114)
    static let ink = Color(light: 0x15171C, dark: 0xF3F4F6)
    static let secondary = Color(light: 0x6A6F7A, dark: 0x9499A3)
    static let accent = Color(light: 0xFF5533, dark: 0xFF6A4A)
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

struct PinEntry: TimelineEntry {
    let date: Date
    let actions: [PinAction]
    var columns: Int = 5
}
private func pinEntry(fetch: Bool = true) -> PinEntry {
    let e = PinStore.loadEnvelope(fetch: fetch)
    var seen = Set<String>()
    let acts = (e?.actions ?? []).filter { $0.inWidget != false }.map { a -> PinAction in
        var a = a
        if seen.contains(a.id) { a.id = a.id + "-" + UUID().uuidString }
        seen.insert(a.id)
        return a
    }
    return PinEntry(date: Date(), actions: acts, columns: e?.cols ?? 5)
}

struct PinProvider: TimelineProvider {
    func placeholder(in context: Context) -> PinEntry {
        pinEntry(fetch: false) // v3.5 placeholder 不给默认，防旧快照冒默认 8 个
    }
    func getSnapshot(in context: Context, completion: @escaping (PinEntry) -> Void) {
        completion(pinEntry()) // v3.14 snapshot 也直连取最新
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PinEntry>) -> Void) {
        // 保存时主 App 定向 reload 实时刷新；10 分钟兜底重渲染（v3.14，旧 30 分钟太久）
        let entry = pinEntry()
        completion(Timeline(entries: [entry],
                            policy: .after(Date().addingTimeInterval(600))))
    }
}

struct PinCellView: View {
    let action: PinAction
    var iconSize: CGFloat = 44
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(hex: action.color))
                    .frame(width: iconSize, height: iconSize)
                if let b64 = action.icon, let d = Data(base64Encoded: b64),
                   let ui = UIImage(data: d) {
                    Image(uiImage: ui).resizable().scaledToFill()
                        .frame(width: iconSize, height: iconSize).cornerRadius(12).clipped()
                } else {
                    Image(systemName: action.symbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(Color.white)
                }
            }
            .frame(width: iconSize, height: iconSize)
            Text(action.name)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(CN.ink).lineLimit(1)
        }
        .frame(height: iconSize + 22)
        .contentShape(Rectangle()) // 整格可点
    }
}

struct PinWidgetView: View {
    @Environment(\.widgetFamily) var family: WidgetFamily
    let entry: PinEntry

    private var cols: Int { family == .systemSmall ? 2 : entry.columns }
    private var limit: Int { family == .systemSmall ? 4 : (family == .systemMedium ? cols * 2 : cols * 4) }
    private var items: [PinAction] { Array(entry.actions.prefix(limit)) }

    private var rows: [[PinAction]] {
        let list = items
        var result: [[PinAction]] = []
        var i = 0
        while i < list.count {
            result.append(Array(list[i..<min(i + cols, list.count)]))
            i += cols
        }
        return result
    }

    // v3.6 直跳分流（系统限制实证）：桌面 WidgetKit 点按默认只激活
    // 宿主 App 并交 URL，自定义 scheme（weixin://、taobao://）没有
    // 直达别的 App 的通道，只能回主 App 转跳闪一下；真直跳只有
    // iOS 17 以下老式 Today（负一屏）和 iOS 27 系统快捷方式选择
    // （v2.7-v3.1 配置传不进已删）。但 http/https 是例外：iOS 18+
    // OpenURLIntent 只认 universal link/https，系统直接开 Safari 或
    // 对应 App，不经主 App。仓库导航站网址全是 https，走这条直开。
    private func isWeb(_ a: PinAction) -> Bool {
        a.url.hasPrefix("https://") || a.url.hasPrefix("http://")
    }
    @ViewBuilder private func cell(_ a: PinAction, icon: CGFloat) -> some View {
        #if canImport(AppIntents)
        if isWeb(a), #available(iOS 18.0, *), let u = URL(string: a.url) {
            Button(intent: OpenURLIntent(u)) { PinCellView(action: a, iconSize: icon) }
                .buttonStyle(.plain)
        } else {
            Link(destination: jumpURL(a)) { PinCellView(action: a, iconSize: icon) }
        }
        #else
        Link(destination: jumpURL(a)) { PinCellView(action: a, iconSize: icon) }
        #endif
    }
    private func jumpURL(_ a: PinAction) -> URL {
        var c = URLComponents()
        c.scheme = "pinwidget"
        c.host = "open"
        c.queryItems = [URLQueryItem(name: "u", value: a.url)]
        return c.url ?? URL(string: "pinwidget://open")!
    }

    var body: some View {
        let list = items
        let rowList = rows
        let colCount = cols
        let content = GeometryReader { geo in
          let itemW = (geo.size.width - CGFloat(colCount - 1) * 12) / CGFloat(colCount)
          let icon = min(44, itemW - 8)
          Group {
            if list.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "bolt.fill").font(.system(size: 28)).foregroundColor(CN.accent)
                    Text("暂无动作").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(CN.ink)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 12) {
                    ForEach(Array(rowList.enumerated()), id: \.offset) { pair in
                        HStack(spacing: 12) {
                            // v3.15：按动作 id 作 identity（load 已唯一化），
                            // 列表变化时不复用旧格子，图标不串位
                            ForEach(pair.element) { a in
                                cell(a, icon: icon).frame(width: itemW).id("\(a.id)-\(a.icon?.count ?? 0)-\(a.name)")
                            }
                            if pair.element.count < colCount {
                                ForEach(0..<(colCount - pair.element.count), id: \.self) { _ in
                                    Color.clear.frame(width: itemW, height: icon + 22)
                                }
                            }
                        }
                    }
                }
            }
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 8)
        // containerBackground 是 iOS 17 API，部署目标 14 须守卫
        if #available(iOS 17.0, *) {
            return AnyView(content.containerBackground(CN.canvas, for: .widget))
        } else {
            return AnyView(content.background(CN.canvas))
        }
    }
}

struct PinWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PinWidget", provider: PinProvider()) { entry in
            PinWidgetView(entry: entry)
        }
        .configurationDisplayName("快捷跳转")
        .description("图标网格")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

@main
struct PinWidgetBundle: WidgetBundle {
    var body: some Widget {
        PinWidget()
        // v3.25 直跳并入本扩展（部署 14，iOS 27 才注册直跳两款）：
        // 单独 iOS 27 appex 自 v3.7 起从未在小组件库出现（用户照片实证
        // 只有图标网格三尺寸），且签名工具易去掉不在描述文件里的 appex；
        // 并入已被系统认的 URL 小组件扩展，低版本只显图标网格。
        if #available(iOS 27.0, *) {
            DirectWidget()
            DirectGridWidget()
        }
    }
}
