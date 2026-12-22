// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import Foundation

struct AppItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var bundleID: String
    var addedAt: Date? // nil for items saved before sorting by added order existed

    var launchURL: URL {
        var c = URLComponents()
        c.scheme = "pinwidget"
        c.host = "open"
        c.path = "/" + bundleID
        return c.url!
    }

    static func bundleID(from url: URL) -> String? {
        guard url.scheme == "pinwidget", url.host() == "open" else { return nil }
        return url.pathComponents.last { $0 != "/" }
    }
}

struct AppList: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var apps: [AppItem]
}

struct Look: Codable, Hashable {
    enum Size: String, Codable, CaseIterable { case small, medium, large }
    enum Side: String, Codable, CaseIterable { case left, centre, right }
    enum Weight: String, Codable, CaseIterable { case light, regular, semibold }
    enum Ink: String, Codable, CaseIterable { case white, black }
    enum Face: String, Codable, CaseIterable { case plain, narrow, round, serif, mono }

    var size = Size.medium
    var side = Side.left
    var weight = Weight.regular
    var ink = Ink.white
    var lowercase = true
    var face = Face.plain

    init() {}

    /// Anything missing keeps its default, so an update never loses saved lists.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        size = (try? c.decode(Size.self, forKey: .size)) ?? size
        side = (try? c.decode(Side.self, forKey: .side)) ?? side
        weight = (try? c.decode(Weight.self, forKey: .weight)) ?? weight
        ink = (try? c.decode(Ink.self, forKey: .ink)) ?? ink
        lowercase = (try? c.decode(Bool.self, forKey: .lowercase)) ?? lowercase
        face = (try? c.decode(Face.self, forKey: .face)) ?? face
    }
}

struct Library: Codable, Hashable {
    var lists: [AppList]
    var look = Look()
    var place: Place?      // weather is off without one
    var showsEvent: Bool?  // optional, so libraries saved before it existed still load

    static let starter = Library(lists: [
        AppList(name: "主页", apps: ["com.apple.mobilephone", "com.apple.MobileSMS", "com.apple.camera",
                                     "com.apple.mobileslideshow", "com.apple.mobilesafari", "com.apple.mobilenotes"]
            .compactMap { id in Catalogue.apple.first { $0.bundleID == id } }
            .map { AppItem(name: $0.name, bundleID: $0.bundleID) })
    ])

    /// The shared container, set by PLAIN_GROUP in the build settings.
    static let group = Bundle.main.object(forInfoDictionaryKey: "PlainGroup") as? String ?? "group.com.donk.pinwidget"
    static let defaults = UserDefaults(suiteName: group) ?? .standard

    /// The list carried over from an earlier install, used until something is saved here.
    static var seed: Library? {
        guard let url = Bundle.main.url(forResource: "Seed", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Library.self, from: data)
    }

    static func load() -> Library {
        guard let data = defaults.data(forKey: "library"),
              let saved = try? JSONDecoder().decode(Library.self, from: data),
              !saved.lists.isEmpty else { return seed ?? starter }
        return saved
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) { Self.defaults.set(data, forKey: "library") }
    }
}

/// Apple's own apps. `scheme` is only the fallback if opening by bundle ID is refused.
enum Catalogue {
    struct Entry { let name, bundleID: String; let scheme: String? }

    static let apple: [Entry] = [
        .init(name: "App Store", bundleID: "com.apple.AppStore", scheme: "itms-apps://"),
        .init(name: "图书", bundleID: "com.apple.iBooks", scheme: "ibooks://"),
        .init(name: "计算器", bundleID: "com.apple.calculator", scheme: "calc://"),
        .init(name: "日历", bundleID: "com.apple.mobilecal", scheme: "calshow://"),
        .init(name: "相机", bundleID: "com.apple.camera", scheme: "camera://"),
        .init(name: "时钟", bundleID: "com.apple.mobiletimer", scheme: "clock-alarm://"),
        .init(name: "通讯录", bundleID: "com.apple.MobileAddressBook", scheme: "contacts://"),
        .init(name: "FaceTime", bundleID: "com.apple.facetime", scheme: "facetime://"),
        .init(name: "文件", bundleID: "com.apple.DocumentsApp", scheme: "shareddocuments://"),
        .init(name: "查找", bundleID: "com.apple.findmy", scheme: "findmy://"),
        .init(name: "健身", bundleID: "com.apple.Fitness", scheme: "fitnessapp://"),
        .init(name: "健康", bundleID: "com.apple.Health", scheme: "x-apple-health://"),
        .init(name: "家庭", bundleID: "com.apple.Home", scheme: "com.apple.home://"),
        .init(name: "邮件", bundleID: "com.apple.mobilemail", scheme: "message://"),
        .init(name: "地图", bundleID: "com.apple.Maps", scheme: "maps://"),
        .init(name: "信息", bundleID: "com.apple.MobileSMS", scheme: "messages://"),
        .init(name: "音乐", bundleID: "com.apple.Music", scheme: "music://"),
        .init(name: "备忘录", bundleID: "com.apple.mobilenotes", scheme: "mobilenotes://"),
        .init(name: "密码", bundleID: "com.apple.Passwords", scheme: nil),
        .init(name: "电话", bundleID: "com.apple.mobilephone", scheme: "mobilephone://"),
        .init(name: "照片", bundleID: "com.apple.mobileslideshow", scheme: "photos-redirect://"),
        .init(name: "播客", bundleID: "com.apple.podcasts", scheme: "podcasts://"),
        .init(name: "提醒事项", bundleID: "com.apple.reminders", scheme: "x-apple-reminderkit://"),
        .init(name: "Safari", bundleID: "com.apple.mobilesafari", scheme: "x-web-search://"),
        .init(name: "设置", bundleID: "com.apple.Preferences", scheme: "App-prefs:"),
        .init(name: "快捷指令", bundleID: "com.apple.shortcuts", scheme: "shortcuts://"),
        .init(name: "语音备忘录", bundleID: "com.apple.VoiceMemos", scheme: "voicememos://"),
        .init(name: "钱包", bundleID: "com.apple.Passbook", scheme: "shoebox://"),
        .init(name: "天气", bundleID: "com.apple.weather", scheme: "weather://"),
    ]

    static let otherSchemes = [
        "net.whatsapp.WhatsApp": "whatsapp://", "com.burbn.instagram": "instagram://",
        "com.spotify.client": "spotify://", "com.google.ios.youtube": "youtube://",
        "com.hammerandchisel.discord": "discord://", "com.toyopagroup.picaboo": "snapchat://",
        "com.google.Gmail": "googlegmail://", "com.google.Maps": "comgooglemaps://",
        "ph.telegra.Telegraph": "tg://", "com.anthropic.claude": "claude://",
    ]

    static func scheme(for bundleID: String) -> URL? {
        (apple.first { $0.bundleID == bundleID }?.scheme ?? otherSchemes[bundleID]).flatMap(URL.init(string:))
    }
}
