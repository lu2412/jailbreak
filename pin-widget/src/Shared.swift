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

    // v2.7 内置图标目录：只给直跳小组件按名称认图标/颜色，编进二进制、
    // 不靠 App Group 同步；不在主 App 默认列表里出现。
    static let catalog: [PinAction] = [
        PinAction(name: "QQ", url: "", symbol: "bubble.left.and.bubble.right.fill", color: "12B7F5"),
        PinAction(name: "微博", url: "", symbol: "eye.fill", color: "E6162D"),
        PinAction(name: "京东", url: "", symbol: "cart.fill", color: "E1251B"),
        PinAction(name: "拼多多", url: "", symbol: "bag.fill", color: "E02E24"),
        PinAction(name: "美团", url: "", symbol: "takeoutbag.and.cup.and.straw.fill", color: "FFC300"),
        PinAction(name: "饿了么", url: "", symbol: "fork.knife", color: "0097FF"),
        PinAction(name: "高德地图", url: "", symbol: "map.fill", color: "0091FF"),
        PinAction(name: "百度地图", url: "", symbol: "mappin.and.ellipse", color: "3385FF"),
        PinAction(name: "网易云音乐", url: "", symbol: "music.note", color: "D33A31"),
        PinAction(name: "QQ音乐", url: "", symbol: "music.note", color: "31C27C"),
        PinAction(name: "哔哩哔哩", url: "", symbol: "play.tv.fill", color: "FB7299"),
        PinAction(name: "知乎", url: "", symbol: "text.bubble.fill", color: "0066FF"),
        PinAction(name: "闲鱼", url: "", symbol: "fish.fill", color: "FFE60F"),
        PinAction(name: "滴滴出行", url: "", symbol: "car.fill", color: "FF7E00"),
        PinAction(name: "12306", url: "", symbol: "tram.fill", color: "2B6CB0"),
        PinAction(name: "相机", url: "", symbol: "camera.fill", color: "007AFF"),
        PinAction(name: "照片", url: "", symbol: "photo.fill", color: "FF9500"),
        PinAction(name: "备忘录", url: "", symbol: "note.text", color: "FFCC00"),
        PinAction(name: "时钟", url: "", symbol: "clock.fill", color: "1C1C1E"),
        PinAction(name: "天气", url: "", symbol: "cloud.sun.fill", color: "3A7BD5"),
        PinAction(name: "Safari", url: "", symbol: "safari.fill", color: "006CFF"),
        PinAction(name: "App Store", url: "", symbol: "bag.fill", color: "0D84FF"),
    ]

    // 全部动作（App 内顺序：已添加在前=预览序，未添加在后）
    static func loadAll() -> [PinAction] {
        if let d = groupDefaults?.data(forKey: key),
           let list = try? JSONDecoder().decode([PinAction].self, from: d), !list.isEmpty {
            return list
        }
        if let d = UserDefaults.standard.data(forKey: key),
           let list = try? JSONDecoder().decode([PinAction].self, from: d), !list.isEmpty {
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
