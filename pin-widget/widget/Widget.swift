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
// 画廊预览无法伪造 SystemShortcut，空状态即预览样式。
@available(iOS 27.0, *)
struct DirectWidgetConfigurationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "快捷直跳" }
    static var description: IntentDescription {
        IntentDescription("点图标直接打开 App，不闪主 App（iOS 27）")
    }
    // v2.9 定责：v2.8 用 [SystemShortcut] 数组参数，编辑页能选（照片实证
    // 新聊天/抖音已选），但小组件实际没内容——SystemShortcut 是不透明
    // 系统值，官方示例只有单个参数，数组值传不进 timeline provider。
    // 改固定槽位：每格一个可选单参数（同类启动器做法），逐格选应用，
    // 未选的格子不显示。旧数组配置作废，升级后须重新逐格选。
    @Parameter(title: "应用 1") var slot1: SystemShortcut?
    @Parameter(title: "应用 2") var slot2: SystemShortcut?
    @Parameter(title: "应用 3") var slot3: SystemShortcut?
    @Parameter(title: "应用 4") var slot4: SystemShortcut?
    @Parameter(title: "应用 5") var slot5: SystemShortcut?
    @Parameter(title: "应用 6") var slot6: SystemShortcut?
    @Parameter(title: "应用 7") var slot7: SystemShortcut?
    @Parameter(title: "应用 8") var slot8: SystemShortcut?
    @Parameter(title: "应用 9") var slot9: SystemShortcut?
    @Parameter(title: "应用 10") var slot10: SystemShortcut?
    @Parameter(title: "应用 11") var slot11: SystemShortcut?
    @Parameter(title: "应用 12") var slot12: SystemShortcut?
    @Parameter(title: "应用 13") var slot13: SystemShortcut?
    @Parameter(title: "应用 14") var slot14: SystemShortcut?
    @Parameter(title: "应用 15") var slot15: SystemShortcut?
    @Parameter(title: "应用 16") var slot16: SystemShortcut?
    @Parameter(title: "应用 17") var slot17: SystemShortcut?
    @Parameter(title: "应用 18") var slot18: SystemShortcut?
    @Parameter(title: "应用 19") var slot19: SystemShortcut?
    @Parameter(title: "应用 20") var slot20: SystemShortcut?
    var selected: [SystemShortcut] {
        [slot1, slot2, slot3, slot4, slot5, slot6, slot7, slot8, slot9, slot10, slot11, slot12, slot13, slot14, slot15, slot16, slot17, slot18, slot19, slot20].compactMap { $0 }
    }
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
        // v2.8 不再 .never：负一屏旧快照会一直挂着点不动，且 iOS 27 有
        // RunSystemShortcutIntent 触发后整块按钮卡死的已知问题（论坛实证，
        // 划走再回来才恢复）。定期重渲染让系统重建按钮；30 分钟一刷在预算内。
        Timeline(entries: [DirectEntry(date: Date(), configuration: configuration)],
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
            return Array(entry.configuration.selected.prefix(limit))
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
            Array(entry.configuration.selected.enumerated())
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
                    Image(systemName: "bolt.fill").font(.system(size: 20)).foregroundColor(CN.accent)
                    Text("长按编辑小组件，逐格添加应用").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(CN.ink)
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

// v2.8 负一屏点不动定责：v2.7 把旧 URL 小组件 kind "PinWidget" 整个删了，
// 系统不会删已放置的旧位（负一屏那个），而是保留成死位——界面还在、
// 点按无任何反应（删 widget 代码旧位变白/点不动是 WidgetKit 已知行为）。
// 修法：旧 kind 也注册成同款直跳（同配置意图/同视图），负一屏旧位原地
// 复活，长按编辑选应用即可，不必删了重加；画廊里标注旧位兼容。
@available(iOS 27.0, *)
struct LegacyDirectWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PinWidget",
                               intent: DirectWidgetConfigurationIntent.self,
                               provider: DirectProvider()) { entry in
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
