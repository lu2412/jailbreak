import Foundation

struct PinAction: Codable, Identifiable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    var url: String
    var symbol: String
    var color: String
    var icon: String? = nil
    // v1.9：是否已添加到小组件（预览上方）。旧数据无此字段=nil=已添加，兼容
    var inWidget: Bool? = nil
}

enum PinStore {
    static let groupID = "group.com.donk.pinwidget"
    static let key = "pin_actions_v1"

    static var groupDefaults: UserDefaults? {
        // App Group 可能被签名工具去掉：容器拿不到就返回 nil，走兜底
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) != nil else { return nil }
        return UserDefaults(suiteName: groupID)
    }
    static var groupAvailable: Bool { groupDefaults != nil }

    static let defaults: [PinAction] = [
        PinAction(name: "微信", url: "weixin://", symbol: "message.fill", color: "07C160"),
        PinAction(name: "支付宝", url: "alipays://", symbol: "yensign.circle.fill", color: "1677FF"),
        PinAction(name: "扫一扫", url: "alipays://platformapi/startapp?saId=10000007", symbol: "qrcode.viewfinder", color: "FF9500"),
        PinAction(name: "淘宝", url: "taobao://", symbol: "bag.fill", color: "FF5000"),
        PinAction(name: "抖音", url: "snssdk1128://", symbol: "music.note", color: "161823"),
        PinAction(name: "小红书", url: "xhsdiscover://", symbol: "book.fill", color: "FF2D55"),
        PinAction(name: "设置", url: "App-Prefs://", symbol: "gearshape.fill", color: "8E8E93"),
        PinAction(name: "相机", url: "camera://", symbol: "camera.fill", color: "007AFF"),
    ]

    // v3.5：信封存档 {ts, actions}，多通道认最新；无存档返回空，
    // 永不回默认（默认只由主 App 首开播种写入，删空后小组件就是空）。
    // App Group 被签名去掉时 group 通道读不到，改直连主 App 本机
    // 同步口 127.0.0.1:18923 取最新并缓存进小组件自己沙盒。
    struct Envelope: Codable { var ts: Double; var actions: [PinAction] }
    static let keyV2 = "pin_actions_v2"

    static func parse(_ d: Data?) -> Envelope? {
        guard let d = d else { return nil }
        if let e = try? JSONDecoder().decode(Envelope.self, from: d) { return e }
        if let list = try? JSONDecoder().decode([PinAction].self, from: d) {
            return Envelope(ts: 0, actions: list) // v1 旧存档
        }
        return nil
    }
    static func groupFileData() -> Data? {
        guard let c = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) else { return nil }
        return try? Data(contentsOf: c.appendingPathComponent("pin_actions_v2.json"))
    }
    static func fetchLocal() {
        guard let url = URL(string: "http://127.0.0.1:18923/actions") else { return }
        var req = URLRequest(url: url); req.timeoutInterval = 1.5
        let sem = DispatchSemaphore(value: 0)
        var got: Data? = nil
        URLSession.shared.dataTask(with: req) { data, _, _ in got = data; sem.signal() }.resume()
        _ = sem.wait(timeout: .now() + 2)
        guard let e = parse(got) else { return }
        let cur = parse(UserDefaults.standard.data(forKey: keyV2))
        if cur == nil || e.ts > cur!.ts {
            UserDefaults.standard.set(got, forKey: keyV2)
        }
    }
    static func loadAll(fetch: Bool = true) -> [PinAction] {
        if fetch { fetchLocal() }
        let cands: [Envelope?] = [
            parse(groupDefaults?.data(forKey: keyV2)),
            parse(groupFileData()),
            parse(UserDefaults.standard.data(forKey: keyV2)),
            parse(groupDefaults?.data(forKey: key)),
            parse(UserDefaults.standard.data(forKey: key)),
        ]
        var best: Envelope? = nil
        for e in cands.compactMap({ $0 }) where best == nil || e.ts > best!.ts { best = e }
        return best?.actions ?? []
    }
    static func load(fetch: Bool = true) -> [PinAction] {
        return loadAll(fetch: fetch).filter { $0.inWidget != false }
    }

    static func save(_ list: [PinAction]) {
        let e = Envelope(ts: Date().timeIntervalSince1970, actions: list)
        guard let d = try? JSONEncoder().encode(e) else { return }
        groupDefaults?.set(d, forKey: keyV2)
        UserDefaults.standard.set(d, forKey: keyV2)
    }
}
