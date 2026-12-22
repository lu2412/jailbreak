// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import AppIntents
import SwiftUI
import WidgetKit

struct ListEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "列表"
    static let defaultQuery = ListQuery()
    let id: String
    let name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct ListQuery: EntityQuery {
    private var all: [ListEntity] { Library.load().lists.map { ListEntity(id: $0.id.uuidString, name: $0.name) } }
    func entities(for identifiers: [String]) async throws -> [ListEntity] { all.filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [ListEntity] { all }
}

/// App 1...11 are optional. iOS only lets a widget open another app directly if the person picks
/// that app in the widget's own settings, so these can't be filled in from the list.
struct LauncherConfig: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "快捷跳转"
    @Parameter(title: "列表") var list: ListEntity?
    @Parameter(title: "显示时间和附加信息", default: true) var showClock: Bool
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

    var direct: [SystemShortcut?] { [app1, app2, app3, app4, app5, app6, app7, app8, app9, app10, app11] }
}

struct LauncherEntry: TimelineEntry {
    var date = Date.now
    var face: Face
    var direct: [SystemShortcut?] = []
    var size = CGSize(width: 338, height: 354)

    /// Everything that is drawn. The last one is kept per size, so there is always something real to show.
    struct Face: Codable {
        var apps: [AppItem]
        var look: Look
        var showClock: Bool
        var extras: Extras?
    }
}

struct LauncherProvider: AppIntentTimelineProvider {
    private func key(_ context: Context) -> String { "last-\(context.family.rawValue)" }

    private func entry(_ config: LauncherConfig, _ context: Context) -> LauncherEntry {
        let library = Library.load()
        let list = library.lists.first { $0.id.uuidString == config.list?.id } ?? library.lists.first
        return LauncherEntry(face: .init(apps: list?.apps ?? [], look: library.look, showClock: config.showClock),
                             direct: config.direct, size: context.displaySize)
    }

    /// iOS shows this whenever it has nothing else ready. It is the last real state, not grey bars.
    func placeholder(in context: Context) -> LauncherEntry {
        if let data = Library.defaults.data(forKey: key(context)),
           let face = try? JSONDecoder().decode(LauncherEntry.Face.self, from: data) { return LauncherEntry(face: face, size: context.displaySize) }
        let library = Library.load()
        return LauncherEntry(face: .init(apps: library.lists.first?.apps ?? [], look: library.look, showClock: true), size: context.displaySize)
    }

    func snapshot(for config: LauncherConfig, in context: Context) async -> LauncherEntry { entry(config, context) }

    /// The same thing again at the next two midnights, for the date.
    private func days(_ entry: LauncherEntry) -> [LauncherEntry] {
        let today = Calendar.current.startOfDay(for: entry.date)
        return [entry] + (1...2).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }.map {
            var later = entry
            later.date = $0
            return later
        }
    }

    /// The clock runs by itself and the app asks for a reload when a list changes. Only weather
    /// and events need refreshing, and the last state stays on screen while that happens.
    func timeline(for config: LauncherConfig, in context: Context) async -> Timeline<LauncherEntry> {
        let library = Library.load()
        var entry = entry(config, context)
        if config.showClock { entry.face.extras = await Extras.load(for: library) }
        if let data = try? JSONEncoder().encode(entry.face) { Library.defaults.set(data, forKey: key(context)) }
        guard config.showClock, library.place != nil || library.showsEvent == true else {
            // Nothing here goes stale. This is only so an update shows up without opening Plain.
            return Timeline(entries: days(entry), policy: .after(.now.addingTimeInterval(3 * 3_600)))
        }
        // An event leaves 10 minutes after it starts.
        let next = min(entry.face.extras?.event.map { $0.start.addingTimeInterval(601) } ?? .distantFuture, .now.addingTimeInterval(1_800))
        return Timeline(entries: days(entry), policy: .after(max(next, .now.addingTimeInterval(300))))
    }
}

struct LauncherWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.widgetContentMargins) private var margins
    let entry: LauncherEntry

    var body: some View {
        LauncherView(apps: entry.face.apps, look: entry.face.look, showClock: entry.face.showClock,
                     extras: entry.face.extras ?? Extras(), day: entry.date,
                     shape: family == .systemMedium ? .medium : family == .systemLarge ? .large : .tall,
                     canvas: CGSize(width: entry.size.width - margins.leading - margins.trailing,
                                    height: entry.size.height - margins.top - margins.bottom),
                     flat: mode != .fullColor) { index, app, label in
            if entry.direct.indices.contains(index), let shortcut = entry.direct[index] {
                AnyView(Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) { label }.buttonStyle(.plain))
            } else {
                AnyView(Link(destination: app.launchURL) { label })
            }
        }
        .unredacted() // never a loading skeleton
        .containerBackground(for: .widget) { Color.clear }
    }
}

struct LauncherWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "launcher", intent: LauncherConfig.self, provider: LauncherProvider()) {
            LauncherWidgetView(entry: $0)
        }
        .configurationDisplayName("快捷跳转")
        .description("应用名字直接排在壁纸上，点按打开。")
        .supportedFamilies([.systemMedium, .systemLarge, .systemExtraLargePortrait])
    }
}

@main
struct PlainWidgets: WidgetBundle {
    var body: some Widget { CalendarWidget() } // v3.39 用户令去掉启动器小组件，只留日历
}
