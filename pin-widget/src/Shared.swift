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

    // 全部动作（App 内顺序：已添加在前=预览序，未添加在后）
    static func loadAll() -> [PinAction] {
        // v3.4：存档存在就以存档为准，空数组=用户删空了，照样返回空；
        // 只有从没存过（无存档）才给默认。旧版把空数组当无存档，
        // 删完小组件又冒出默认 8 个（用户真机实证）。
        if let d = groupDefaults?.data(forKey: key),
           let list = try? JSONDecoder().decode([PinAction].self, from: d) {
            return list
        }
        if let d = UserDefaults.standard.data(forKey: key),
           let list = try? JSONDecoder().decode([PinAction].self, from: d) {
            return list
        }
        return defaults
    }
    // 只返回已添加到小组件的（顺序即 App 内预览顺序，小组件照此展示）；全被移除时返回空
    static func load() -> [PinAction] {
        let all = loadAll()
        // 无存档时 loadAll 给默认（全已添加）；有存档时按 inWidget 过滤保序
        if groupDefaults?.data(forKey: key) == nil && UserDefaults.standard.data(forKey: key) == nil {
            return all
        }
        return all.filter { $0.inWidget != false }
    }

    static func save(_ list: [PinAction]) {
        guard let d = try? JSONEncoder().encode(list) else { return }
        groupDefaults?.set(d, forKey: key)
        UserDefaults.standard.set(d, forKey: key)
    }
}
