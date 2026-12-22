// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import EventKit
import Foundation

struct Place: Codable, Hashable { var name: String; var latitude, longitude: Double }

/// The bits around the list. Kept with the last drawn state, so they show at once too.
struct Extras: Codable, Hashable {
    struct Event: Codable, Hashable { var title: String; var start: Date }
    var weather: String?
    var event: Event?

    static func load(for library: Library) async -> Extras {
        async let weather = Weather.now(library.place)
        return Extras(weather: await weather, event: library.showsEvent == true ? nextEvent() : nil)
    }

    /// The next timed event in the coming 24 hours, or one that started in the last 10 minutes.
    private static func nextEvent() -> Event? {
        guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else { return nil }
        let store = EKEventStore()
        let from = Date.now.addingTimeInterval(-600)
        let search = store.predicateForEvents(withStart: from, end: .now.addingTimeInterval(86_400), calendars: nil)
        return store.events(matching: search)
            .filter { !$0.isAllDay && $0.startDate >= from }
            .min { $0.startDate < $1.startDate }
            .map { Event(title: $0.title ?? "日程", start: $0.startDate) }
    }
}

/// Open-Meteo: free, no key, no account. It is only sent the coordinates of the city picked in Plain.
enum Weather {
    private struct Saved: Codable { var place: Place; var text: String; var at: Date }

    static func now(_ place: Place?) async -> String? {
        guard let place else { return nil }
        let saved = Library.defaults.data(forKey: "weather")
            .flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
            .flatMap { $0.place == place ? $0 : nil }
        if let saved, -saved.at.timeIntervalSinceNow < 1_200 { return saved.text }
        if let text = await fetch(place) {
            if let data = try? JSONEncoder().encode(Saved(place: place, text: text, at: .now)) {
                Library.defaults.set(data, forKey: "weather")
            }
            return text
        }
        return saved.flatMap { -$0.at.timeIntervalSinceNow < 10_800 ? $0.text : nil } // offline: up to 3 hours old
    }

    private struct Reply: Decodable {
        struct Current: Decodable { let temperature_2m: Double; let weather_code: Int }
        let current: Current
    }

    private static func fetch(_ place: Place) async -> String? {
        var url = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        url.queryItems = [
            .init(name: "latitude", value: String(format: "%.2f", place.latitude)),
            .init(name: "longitude", value: String(format: "%.2f", place.longitude)),
            .init(name: "current", value: "temperature_2m,weather_code"),
            .init(name: "temperature_unit", value: Locale.current.measurementSystem == .us ? "fahrenheit" : "celsius"),
        ]
        guard let (data, _) = try? await URLSession.shared.data(for: URLRequest(url: url.url!, timeoutInterval: 5)),
              let now = try? JSONDecoder().decode(Reply.self, from: data).current else { return nil }
        return "\(Int(now.temperature_2m.rounded()))° \(word(now.weather_code))"
    }

    private static func word(_ code: Int) -> String {
        switch code {
        case 0, 1: "晴"
        case 2, 3: "多云"
        case 45, 48: "雾"
        case 71...77, 85, 86: "雪"
        case 95...99: "雷雨"
        default: "雨"
        }
    }

    static func cities(_ name: String) async throws -> [(label: String, place: Place)] {
        struct Reply: Decodable {
            struct City: Decodable { let name: String; let latitude, longitude: Double; let admin1, country: String? }
            let results: [City]?
        }
        var url = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        url.queryItems = [.init(name: "name", value: name), .init(name: "count", value: "10")]
        let (data, _) = try await URLSession.shared.data(from: url.url!)
        return try JSONDecoder().decode(Reply.self, from: data).results?.map { c in
            ([c.name, c.admin1, c.country].compactMap(\.self).joined(separator: ", "),
             Place(name: c.name, latitude: c.latitude, longitude: c.longitude))
        } ?? []
    }
}
