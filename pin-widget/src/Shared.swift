import Foundation
import Darwin

struct PinAction: Codable, Identifiable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    var url: String
    var symbol: String
    var color: String
    var icon: String? = nil
    // v1.9：是否已添加到小组件（预览上方）。旧数据无此字段=nil=已添加，兼容
    var inWidget: Bool? = nil

    // v3.14：容错解码。旧版合成 Codable 只要一条动作缺 id/symbol/color
    // 字段，整份信封解码失败，小组件就回退到更旧的缓存存档（只剩
    // 一个淘宝就是这种旧状态）。缺字段给默认值，一条坏不拖垮整档。
    enum CodingKeys: String, CodingKey { case id, name, url, symbol, color, icon, inWidget }
    init(id: String = UUID().uuidString, name: String, url: String,
         symbol: String, color: String, icon: String? = nil, inWidget: Bool? = nil) {
        self.id = id; self.name = name; self.url = url
        self.symbol = symbol; self.color = color; self.icon = icon; self.inWidget = inWidget
    }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        if id.isEmpty { id = UUID().uuidString }
        name = (try? c.decode(String.self, forKey: .name)) ?? ""
        url = (try? c.decode(String.self, forKey: .url)) ?? ""
        symbol = (try? c.decode(String.self, forKey: .symbol)) ?? "app.fill"
        color = (try? c.decode(String.self, forKey: .color)) ?? "007AFF"
        icon = try? c.decodeIfPresent(String.self, forKey: .icon)
        inWidget = try? c.decodeIfPresent(Bool.self, forKey: .inWidget)
    }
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
    struct Envelope: Codable { var ts: Double; var actions: [PinAction]; var columns: Int? = nil
        var cols: Int { min(6, max(3, columns ?? 5)) } }
    static let keyV2 = "pin_actions_v2"

    static func parse(_ d: Data?) -> Envelope? {
        guard let d = d else { return nil }
        if let e = try? JSONDecoder().decode(Envelope.self, from: d) { return e }
        if let list = try? JSONDecoder().decode([PinAction].self, from: d) {
            return Envelope(ts: 0, actions: list, columns: nil) // v1 旧存档
        }
        return nil
    }
    static func groupFileData() -> Data? {
        guard let c = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) else { return nil }
        return try? Data(contentsOf: c.appendingPathComponent("pin_actions_v2.json"))
    }
    // v3.15：直连同步口取到的就是主 App 真值，无条件采用并缓存，
    // 不再比 ts——旧缓存 ts 更大（旧版每次打开 bump）时，v3.14 把
    // 新存档丢掉继续读旧缓存，小组件永远只剩一个淘宝。连不上才
    // 退回多通道缓存认最新。裸 socket+非阻塞 connect 0.8s 超时，
    // 主 App 挂起时不拖 timeline。
    static func fetchLocal() -> Envelope? {
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        if fd < 0 { return nil }
        defer { close(fd) }
        var tv = timeval(tv_sec: 0, tv_usec: 800_000)
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = in_port_t(18923).bigEndian
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")
        let flags = fcntl(fd, F_GETFL, 0)
        _ = fcntl(fd, F_SETFL, flags | O_NONBLOCK)
        let rc = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        if rc != 0 {
            if errno != EINPROGRESS { return nil }
            var wf = fd_set()
            // fd_set 手工置位（Swift 无 FD_SET 宏）
            withUnsafeMutablePointer(to: &wf) { ptr in
                let words = UnsafeMutableRawPointer(ptr).assumingMemoryBound(to: Int32.self)
                words[Int(fd) / 32] |= Int32(1) << Int32(Int(fd) % 32)
            }
            var ctv = timeval(tv_sec: 0, tv_usec: 800_000)
            if select(fd + 1, nil, &wf, nil, &ctv) <= 0 { return nil }
            var err: Int32 = 0
            var len = socklen_t(MemoryLayout<Int32>.size)
            getsockopt(fd, SOL_SOCKET, SO_ERROR, &err, &len)
            if err != 0 { return nil }
        }
        _ = fcntl(fd, F_SETFL, flags)
        let req = "GET /actions HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n"
        _ = req.withCString { send(fd, $0, strlen($0), 0) }
        var data = Data()
        var buf = [UInt8](repeating: 0, count: 16384)
        while true {
            let n = recv(fd, &buf, buf.count, 0)
            if n <= 0 { break }
            data.append(buf, count: n)
            if data.count > 4_000_000 { break }
        }
        guard let sep = data.range(of: Data("\r\n\r\n".utf8)) else { return nil }
        let body = data.subdata(in: sep.upperBound..<data.count)
        guard let e = parse(body) else { return nil }
        UserDefaults.standard.set(body, forKey: keyV2)
        UserDefaults.standard.synchronize()
        return e
    }
    static func loadEnvelope(fetch: Bool = true) -> Envelope? {
        if fetch, let live = fetchLocal() { return live }
        let cands: [Envelope?] = [
            parse(groupDefaults?.data(forKey: keyV2)),
            parse(groupFileData()),
            parse(UserDefaults.standard.data(forKey: keyV2)),
            parse(groupDefaults?.data(forKey: key)),
            parse(UserDefaults.standard.data(forKey: key)),
        ]
        var best: Envelope? = nil
        for e in cands.compactMap({ $0 }) where best == nil || e.ts > best!.ts { best = e }
        return best
    }
    static func loadAll(fetch: Bool = true) -> [PinAction] {
        return loadEnvelope(fetch: fetch)?.actions ?? []
    }
    static func load(fetch: Bool = true) -> [PinAction] {
        var seen = Set<String>()
        return loadAll(fetch: fetch).filter { $0.inWidget != false }.map { a in
            // v3.14：id 重复会让 SwiftUI ForEach 复用错位（淘宝显示
            // 微信图标）。内存里把重复 id 唯一化，图标只认动作自身字段。
            var a = a
            if seen.contains(a.id) { a.id = a.id + "-" + UUID().uuidString }
            seen.insert(a.id)
            return a
        }
    }

    static func save(_ list: [PinAction]) {
        let e = Envelope(ts: Date().timeIntervalSince1970, actions: list)
        guard let d = try? JSONEncoder().encode(e) else { return }
        groupDefaults?.set(d, forKey: keyV2)
        UserDefaults.standard.set(d, forKey: keyV2)
    }
}
