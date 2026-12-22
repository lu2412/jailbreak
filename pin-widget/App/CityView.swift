// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import SwiftUI

struct CityView: View {
    @Binding var place: Place?
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var found: [(label: String, place: Place)] = []
    @State private var failed = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(found, id: \.place) { hit in
                    Button(hit.label) { place = hit.place; dismiss() }.foregroundStyle(Color.primary)
                }
                if failed { Text("城市搜索暂时不可用。").foregroundStyle(.secondary) }
                if place != nil { Button("关闭天气", role: .destructive) { place = nil; dismiss() } }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "城市")
            .navigationTitle("天气").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } } }
            .task(id: query) {
                failed = false
                let name = query.trimmingCharacters(in: .whitespaces)
                guard name.count > 1 else { found = []; return }
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                do { let hits = try await Weather.cities(name); if !Task.isCancelled { found = hits } }
                catch { if !Task.isCancelled { found = []; failed = true } }
            }
        }
    }
}
