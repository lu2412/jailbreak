// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import SwiftUI

/// Apple's apps from a built-in list, everything else from App Store search, and any bundle ID by hand
/// (for sideloaded apps).
struct AddAppsView: View {
    @Binding var apps: [AppItem]
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var results: [Hit] = []
    @State private var offline = false

    private struct Hit: Decodable, Hashable { let trackName, bundleId: String }
    private struct Reply: Decodable { let results: [Hit] }

    private var term: String { query.trimmingCharacters(in: .whitespaces) }
    private var apple: [Catalogue.Entry] {
        Catalogue.apple.filter { term.isEmpty || $0.name.localizedCaseInsensitiveContains(term) }
    }

    var body: some View {
        NavigationStack {
            List {
                if term.contains("."), !term.contains(" ") {
                    Section("Bundle ID") { row(term.split(separator: ".").last.map(String.init) ?? term, term) }
                }
                if !apple.isEmpty {
                    Section("苹果应用") { ForEach(apple, id: \.bundleID) { row($0.name, $0.bundleID) } }
                }
                if !results.isEmpty {
                    Section("App Store") { ForEach(results, id: \.bundleId) { row(Self.short($0.trackName), $0.bundleId) } }
                }
                if offline { Text("App Store 搜索暂时不可用。").foregroundStyle(.secondary) }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "应用名或 Bundle ID")
            .autocorrectionDisabled().textInputAutocapitalization(.never)
            .navigationTitle("添加应用").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
            .task(id: term) { await search() }
        }
    }

    private func row(_ name: String, _ bundleID: String) -> some View {
        let added = apps.contains { $0.bundleID == bundleID }
        return Button {
            if added { apps.removeAll { $0.bundleID == bundleID } } else { apps.append(AppItem(name: name, bundleID: bundleID, addedAt: .now)) }
        } label: {
            HStack {
                Text(name).foregroundStyle(Color.primary)
                Spacer()
                Image(systemName: added ? "checkmark.circle.fill" : "plus.circle")
            }
        }
        .accessibilityValue(added ? "已添加" : "")
    }

    private func search() async {
        offline = false
        guard term.count > 1 else { results = []; return }
        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled else { return }
        var url = URLComponents(string: "https://itunes.apple.com/search")!
        url.queryItems = [.init(name: "term", value: term), .init(name: "entity", value: "software"),
                          .init(name: "country", value: Locale.current.region?.identifier ?? "GB"), .init(name: "limit", value: "20")]
        do {
            let (data, _) = try await URLSession.shared.data(from: url.url!)
            let hits = try JSONDecoder().decode(Reply.self, from: data).results
            if !Task.isCancelled { results = hits }
        } catch {
            if !Task.isCancelled { results = []; offline = true }
        }
    }

    /// "Spotify: Music and Podcasts" -> "Spotify"
    private static func short(_ name: String) -> String {
        let cut = name.split(maxSplits: 1, whereSeparator: { ":–—|".contains($0) }).first.map(String.init) ?? name
        return (cut.components(separatedBy: " - ").first ?? cut).trimmingCharacters(in: .whitespaces)
    }
}
