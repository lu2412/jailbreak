import SwiftUI
import WidgetKit

@main
struct PinWidgetApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    @State private var actions: [PinAction] = PinStore.load()
    @State private var editing: PinAction? = nil
    @State private var adding = false
    @Environment(\.openURL) var openURL

    var body: some View {
        NavigationView {
            List {
                if !PinStore.groupAvailable {
                    Section {
                        Label("App Group 未生效（签名工具去掉了），小组件只能显示默认动作，编辑不会同步。换带 App Group 的证书签可解决。", systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote).foregroundColor(.orange)
                    }
                }
                Section(header: Text("动作（点按测试跳转，长按拖动排序）")) {
                    ForEach(actions) { a in
                        HStack(spacing: 12) {
                            Image(systemName: a.symbol)
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .background(Color(hex: a.color))
                                .cornerRadius(9)
                            VStack(alignment: .leading) {
                                Text(a.name)
                                Text(a.url).font(.caption).foregroundColor(.secondary).lineLimit(1)
                            }
                            Spacer()
                            Button { editing = a } label: { Image(systemName: "pencil") }
                                .buttonStyle(.borderless)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { if let u = URL(string: a.url) { openURL(u) } }
                    }
                    .onDelete { actions.remove(atOffsets: $0); persist() }
                    .onMove { actions.move(fromOffsets: $0, toOffset: $1); persist() }
                }
                Section {
                    Button { adding = true } label: { Label("添加动作", systemImage: "plus.circle.fill") }
                }
                Section(footer: Text("桌面长按添加「Pin跳转」小组件即可。版本 1.0")) {}
            }
            .navigationTitle("Pin跳转")
            .toolbar { EditButton() }
            .sheet(item: $editing) { a in
                EditView(action: a) { saved in
                    if let i = actions.firstIndex(where: { $0.id == saved.id }) { actions[i] = saved }
                    persist()
                }
            }
            .sheet(isPresented: $adding) {
                EditView(action: PinAction(name: "", url: "", symbol: "app.fill", color: "007AFF")) { saved in
                    actions.append(saved); persist()
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    func persist() {
        PinStore.save(actions)
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct EditView: View {
    @State var action: PinAction
    var onSave: (PinAction) -> Void
    @Environment(\.dismiss) var dismiss
    let symbols = ["app.fill","message.fill","qrcode.viewfinder","bag.fill","music.note","book.fill","gearshape.fill","camera.fill","phone.fill","envelope.fill","map.fill","cart.fill","play.fill","star.fill","heart.fill","bolt.fill"]
    let colors = ["007AFF","07C160","FF2D55","FF9500","FF5000","1677FF","AF52DE","8E8E93","161823","34C759"]

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("名称")) { TextField("如：微信扫一扫", text: $action.name) }
                Section(header: Text("URL Scheme")) {
                    TextField("如：weixin://scanqrcode", text: $action.url)
                        .autocapitalization(.none).disableAutocorrection(true)
                }
                Section(header: Text("图标")) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8)) {
                        ForEach(symbols, id: \.self) { s in
                            Image(systemName: s).font(.title3)
                                .frame(width: 38, height: 38)
                                .background(action.symbol == s ? Color(hex: action.color) : Color.gray.opacity(0.15))
                                .foregroundColor(action.symbol == s ? .white : .primary)
                                .cornerRadius(9)
                                .onTapGesture { action.symbol = s }
                        }
                    }
                }
                Section(header: Text("颜色")) {
                    HStack {
                        ForEach(colors, id: \.self) { c in
                            Circle().fill(Color(hex: c)).frame(width: 30, height: 30)
                                .overlay(Circle().stroke(Color.primary, lineWidth: action.color == c ? 2 : 0))
                                .onTapGesture { action.color = c }
                        }
                    }
                }
            }
            .navigationTitle(action.name.isEmpty ? "添加动作" : "编辑动作")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { onSave(action); dismiss() }
                        .disabled(action.name.isEmpty || action.url.isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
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
