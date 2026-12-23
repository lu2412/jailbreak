// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import EventKit
import SwiftUI

struct EditorView: View {
    @Binding var library: Library
    @State private var current: UUID?
    @State private var adding = false
    @State private var naming: Naming?
    @State private var draft = ""
    @State private var pickingCity = false
    @State private var calendarDenied = false
    @State private var extras = Extras()
    @State private var sorted = false

    private enum Naming { case new, rename }

    private var index: Int { library.lists.firstIndex { $0.id == current } ?? 0 }

    var body: some View {
        NavigationStack {
            List {
                Section { Preview(apps: library.lists[index].apps, look: library.look, extras: extras) }
                    .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)

                Section {
                    ForEach($library.lists[index].apps) { $app in
                        HStack(spacing: 10) {
                            Image(systemName: "line.3.horizontal").foregroundStyle(.secondary)
                            TextField(app.bundleID, text: $app.name).submitLabel(.done)
                        }
                    }
                    .onMove { library.lists[index].apps.move(fromOffsets: $0, toOffset: $1) }
                    .onDelete { library.lists[index].apps.remove(atOffsets: $0) }
                    Button("添加应用", systemImage: "plus") { adding = true }
                } header: {
                    HStack {
                        Text("应用（拖动排序）")
                        Spacer()
                        Menu("排序", systemImage: "arrow.up.arrow.down") {
                            Button("按名称拼音") { sortApps(byName: true) }
                            Button("按添加顺序") { sortApps(byName: false) }
                        }
                        .font(.subheadline).textCase(nil)
                    }
                } footer: {
                    Text("点按改名，按住左侧手柄拖动排序（或点左上「编辑」），左滑删除。中号小组件显示前 \(LauncherView.capacity(.medium, clock: true)) 个，大号前 \(LauncherView.capacity(.large, clock: true)) 个，超大号前 \(LauncherView.capacity(.tall, clock: true)) 个。版本 3.41")
                }

                Section("附加显示") {
                    Button { pickingCity = true } label: {
                        LabeledContent("天气", value: library.place?.name ?? "关")
                    }
                    .foregroundStyle(Color.primary)
                    Toggle("下一个日程", isOn: .init(get: { library.showsEvent == true }, set: setEvent))
                }

                Section("外观") {
                    choice("大小", $library.look.size)
                    choice("对齐", $library.look.side)
                    choice("粗细", $library.look.weight)
                    Picker("字体", selection: $library.look.face) {
                        ForEach(Look.Face.allCases, id: \.self) { Text(Self.label($0.rawValue)).tag($0) }
                    }
                    choice("文字颜色", $library.look.ink)
                    Toggle("小写", isOn: $library.look.lowercase)
                }

                Section("不经过快捷跳转直接打开") {
                    Text("长按桌面小组件，点编辑小组件。应用 1 选列表第一个应用，应用 2 选第二个，依次对位。没选的会经过快捷跳转打开。列表顺序改了，这里也要跟着改。")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(library.lists[index].name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .topBarTrailing) { listMenu }
            }
            .alert("顺序已改", isPresented: $sorted) {
                Button("好") {}
            } message: { Text("桌面长按小组件点编辑，应用 1、应用 2…按新顺序重新选对应应用，不然点按打开的还是旧位置的应用。") }
            .task(id: [library.place?.name, library.showsEvent?.description]) { extras = await Extras.load(for: library) }
            .sheet(isPresented: $pickingCity) { CityView(place: $library.place) }
            .alert("快捷跳转看不到你的日历", isPresented: $calendarDenied) {
                Button("好") {}
            } message: { Text("在设置 > App > 快捷跳转 > 日历里打开。") }
            .sheet(isPresented: $adding) { AddAppsView(apps: $library.lists[index].apps) }
            .alert(naming == .rename ? "重命名列表" : "新建列表",
                   isPresented: .init(get: { naming != nil }, set: { if !$0 { naming = nil } })) {
                TextField("名称", text: $draft)
                Button("取消", role: .cancel) {}
                Button("保存") { [naming] in commit(naming) }
            }
        }
    }

    private var listMenu: some View {
        Menu("列表", systemImage: "list.bullet") {
            Picker("列表", selection: .init(get: { library.lists[index].id }, set: { current = $0 })) {
                ForEach(library.lists) { Text($0.name).tag($0.id) }
            }
            Divider()
            Button("新建列表", systemImage: "plus") { draft = ""; naming = .new }
            Button("重命名", systemImage: "pencil") { draft = library.lists[index].name; naming = .rename }
            if library.lists.count > 1 {
                Button("删除列表", systemImage: "trash", role: .destructive) {
                    let gone = index
                    current = library.lists[gone == 0 ? 1 : 0].id
                    library.lists.remove(at: gone)
                }
            }
        }
    }

    private func sortApps(byName: Bool) {
        withAnimation {
            if byName {
                library.lists[index].apps.sort {
                    $0.name.compare($1.name, locale: Locale(identifier: "zh_CN")) == .orderedAscending
                }
            } else {
                // Items saved before addedAt existed keep their current relative order, first.
                library.lists[index].apps = library.lists[index].apps.enumerated()
                    .sorted { ($0.element.addedAt ?? .distantPast, $0.offset) < ($1.element.addedAt ?? .distantPast, $1.offset) }
                    .map(\.element)
            }
        }
        sorted = true
    }

    private func setEvent(_ on: Bool) {
        guard on else { library.showsEvent = false; return }
        Task {
            if (try? await EKEventStore().requestFullAccessToEvents()) == true { library.showsEvent = true }
            else { calendarDenied = true }
        }
    }

    private func commit(_ action: Naming?) {
        let name = draft.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        if action == .rename {
            library.lists[index].name = name
        } else {
            let list = AppList(name: name, apps: [])
            library.lists.append(list)
            current = list.id
        }
    }

    private static func label(_ raw: String) -> String {
        ["small": "小", "medium": "中", "large": "大", "left": "左", "centre": "中", "right": "右",
         "light": "细", "regular": "常规", "semibold": "半粗", "white": "白", "black": "黑",
         "plain": "默认", "narrow": "窄", "round": "圆体", "serif": "衬线", "mono": "等宽"][raw] ?? raw
    }

    private func choice<T: RawRepresentable & CaseIterable & Hashable>(_ title: String, _ value: Binding<T>) -> some View
    where T.RawValue == String, T.AllCases: RandomAccessCollection {
        LabeledContent(title) {
            Picker(title, selection: value) {
                ForEach(T.allCases, id: \.self) { Text(Self.label($0.rawValue)).tag($0) }
            }
            .pickerStyle(.segmented).frame(maxWidth: 230)
        }
    }
}

/// The widget over a few sample wallpapers. Tap the wallpaper to change it.
private struct Preview: View {
    let apps: [AppItem]
    let look: Look
    let extras: Extras
    @State private var wallpaper = 0

    private static let wallpapers: [[Color]] = [
        [.indigo, .blue, .teal], [.orange, .pink, .purple], [.black, .gray, .black], [.green, .mint, .yellow],
    ]

    var body: some View {
        GeometryReader { geo in
            LauncherView(apps: apps, look: look, showClock: true, extras: extras, shape: .large, canvas: geo.size)
        }
            .allowsHitTesting(false)
            .padding(18)
            .aspectRatio(0.95, contentMode: .fit)
            .padding(22)
            .background {
                LinearGradient(colors: Self.wallpapers[wallpaper], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            .clipShape(.rect(cornerRadius: 34))
            .contentShape(Rectangle())
            .onTapGesture { withAnimation { wallpaper = (wallpaper + 1) % Self.wallpapers.count } }
            .accessibilityLabel("小组件预览")
    }
}
