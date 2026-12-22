// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import SwiftUI
import WidgetKit

@main
struct PlainApp: App {
    @State private var library = Library.load()
    @State private var launching = false
    @State private var failed: String?
    @State private var shown = Library.load() // what the widgets were last told to draw
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            EditorView(library: $library)
                .task { redrawAfterUpdate() }
                .opacity(launching ? 0 : 1) // nothing flashes up on the way to the other app
                .onOpenURL { url in
                    guard let bundleID = AppItem.bundleID(from: url) else { return }
                    launching = true
                    Task {
                        if await !Launcher.open(bundleID) {
                            launching = false
                            failed = library.lists.flatMap(\.apps).first { $0.bundleID == bundleID }?.name ?? bundleID
                        }
                    }
                }
                .onChange(of: library) { _, new in new.save() }
                .onChange(of: phase) { _, new in
                    guard new == .background else { return }
                    if library != shown { WidgetCenter.shared.reloadAllTimelines(); shown = library }
                    launching = false
                }
                .alert("打不开\(failed ?? "")", isPresented: .init(get: { failed != nil }, set: { if !$0 { failed = nil } })) {
                    Button("好") {}
                } message: { Text("确认它已装在这台 iPhone 上。") }
        }
    }

    /// iOS can keep showing what the previous version drew, so the first run of each build asks for a redraw.
    private func redrawAfterUpdate() {
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String
        guard Library.defaults.string(forKey: "drawnBuild") != build else { return }
        WidgetCenter.shared.reloadAllTimelines()
        Library.defaults.set(build, forKey: "drawnBuild")
    }
}
