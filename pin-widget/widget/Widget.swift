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

// v1.6：iOS 27 新 API RunSystemShortcutIntent，同类（Launcher Quick Widget /
// Plain Launcher）不闪直跳就是它。SystemShortcut 不能程序构造：用户长按
// 小组件「编辑小组件」亲自选 App/快捷指令，系统直跳不经过主 App。
// v2.7 起只留直跳小组件，URL 转跳小组件已删（点按不回主 App）。
// 配置意图在 src/DirectIntent.swift（主 App+扩展双编，见该文件定责）。
// 画廊预览无法伪造 SystemShortcut，空状态即预览样式。
@available(iOS 27.0, *)
struct DirectEntry: TimelineEntry {
    let date: Date
    let shortcuts: [SystemShortcut]
}

@available(iOS 27.0, *)
struct DirectProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DirectEntry {
        DirectEntry(date: Date(), shortcuts: [])
    }
    func snapshot(for configuration: DirectWidgetConfigurationIntent, in context: Context) async -> DirectEntry {
        DirectEntry(date: Date(), shortcuts: configuration.selected)
    }
    func timeline(for configuration: DirectWidgetConfigurationIntent, in context: Context) async -> Timeline<DirectEntry> {
        Timeline(entries: [DirectEntry(date: Date(), shortcuts: configuration.selected)],
                 policy: .after(Date().addingTimeInterval(1800)))
    }
}

@available(iOS 27.0, *)
struct LegacyProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DirectEntry {
        DirectEntry(date: Date(), shortcuts: [])
    }
    func snapshot(for configuration: LegacyWidgetConfigurationIntent, in context: Context) async -> DirectEntry {
        DirectEntry(date: Date(), shortcuts: configuration.selected)
    }
    func timeline(for configuration: LegacyWidgetConfigurationIntent, in context: Context) async -> Timeline<DirectEntry> {
        Timeline(entries: [DirectEntry(date: Date(), shortcuts: configuration.selected)],
                 policy: .after(Date().addingTimeInterval(1800)))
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
    let index: Int
    // App 内同名动作（用户追加：图标参考 App 内自定义图标）
    var matched: PinAction? = nil
    private var name: String {
        let t = shortcut.titleString.trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? "应用\(index + 1)" : t
    }
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(hex: matched?.color ?? color))
                    .frame(width: 44, height: 44)
                if let a = matched, let b64 = a.icon, let d = Data(base64Encoded: b64), let ui = UIImage(data: d) {
                    Image(uiImage: ui).resizable().scaledToFill()
                        .frame(width: 44, height: 44).cornerRadius(12).clipped()
                } else if let a = matched {
                    Image(systemName: a.symbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(Color.white)
                } else if !shortcut.titleString.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text(String(name.prefix(1)))
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(Color.white)
                } else {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(Color.white)
                }
            }
            .frame(width: 44, height: 44)
            Text(name)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(CN.ink).lineLimit(1)
        }
        .frame(width: 56, height: 66)
        .contentShape(Rectangle()) // 整格可点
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
    // v2.7 不用 App Group 同步：直跳的选择与顺序由系统存在小组件配置里，
    // 图标先认 App 同步过来的同名动作（Group 生效时），再认内置目录
    // （编进小组件二进制，常见 App 不靠同步也有图标/颜色）。
    private var iconActions: [PinAction] { appActions + PinStore.catalog }

    // 展示顺序按 App 内排序（同名动作在 App 里的位置），图标参考 App 内
    // 自定义图标/符号色；App 里没有同名的排后面保原序。跳转仍是
    // RunSystemShortcutIntent 直跳，排序/图标只是展示层。
    private var items: [SystemShortcut] {
        // 无 App Group 时不按 App 内序重排，保用户在小组件编辑里的顺序
        guard PinStore.groupAvailable else {
            return Array(entry.shortcuts.prefix(limit))
        }
        let actions: [PinAction] = appActions
        func appIndex(_ sc: SystemShortcut) -> Int {
            let key: String = sc.titleKey
            let idx: Int? = actions.firstIndex { (a: PinAction) -> Bool in
                a.name.lowercased().trimmingCharacters(in: .whitespaces) == key
            }
            return idx ?? Int.max
        }
        let enumerated: [(offset: Int, element: SystemShortcut)] =
            Array(entry.shortcuts.enumerated())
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
        return iconActions.first { (a: PinAction) -> Bool in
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
                    Image(systemName: "bolt.fill").font(.system(size: 28)).foregroundColor(CN.accent)
                    Text("长按编辑小组件，逐格添加应用（v3.1）").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(CN.ink)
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
                                                   index: item.offset,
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
        AppIntentConfiguration(kind: "PinWidgetDirectV31",
                               intent: DirectWidgetConfigurationIntent.self,
                               provider: DirectProvider()) { entry in
            DirectWidgetView(entry: entry)
        }
        .configurationDisplayName("快捷直跳（推荐·不闪）")
        .description("iOS 27 直跳不闪：长按编辑小组件选 App/快捷指令")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .promptsForUserConfiguration()
    }
}

// v2.8 负一屏点不动定责：v2.7 把旧 URL 小组件 kind "PinWidget" 整个删了，
// 系统不会删已放置的旧位（负一屏那个），而是保留成死位——界面还在、
// 点按无任何反应（删 widget 代码旧位变白/点不动是 WidgetKit 已知行为）。
// 修法：旧 kind 也注册成同款直跳（同配置意图/同视图），负一屏旧位原地
// 复活，长按编辑选应用即可，不必删了重加；画廊里标注旧位兼容。
@available(iOS 27.0, *)
struct LegacyDirectWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PinWidget",
                               intent: LegacyWidgetConfigurationIntent.self,
                               provider: LegacyProvider()) { entry in
            DirectWidgetView(entry: entry)
        }
        .configurationDisplayName("快捷直跳（旧位兼容）")
        .description("负一屏/桌面旧位兼容：同为 iOS 27 直跳，长按编辑选 App")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// 只留系统直跳（旧 kind 亦直跳，见上）。WidgetBundleBuilder 不支持
// body 里 if/else 可用性分支，改可用性标注：整个 bundle 标 iOS 27；
// iOS 27 以下无小组件（直跳本就需 27）。
@available(iOS 27.0, *)
@main
struct PinWidgetBundle: WidgetBundle {
    var body: some Widget {
        DirectWidget()
        LegacyDirectWidget()
    }
}
