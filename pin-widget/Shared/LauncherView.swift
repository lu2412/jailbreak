// 来源：sennnen/plain（MIT，见 LICENSE-plain.txt），直接使用其源码，界面改中文、标识换快捷跳转。
import SwiftUI

/// The widget's whole face: a plain list of names, with the time, date, weather and next event around it.
/// Text only, no background. The app's preview uses it too.
struct LauncherView: View {
    enum Shape: String { case medium, large, tall }

    let apps: [AppItem]
    let look: Look
    let showClock: Bool
    var extras = Extras()
    var day = Date.now
    let shape: Shape
    let canvas: CGSize // the room inside the margins, so the names can be sized to fill it
    var flat = false // the system recolours the text (Clear and Tinted icon styles), so drop the shadow
    /// Wraps a name in whatever opens it. By default a link that goes through Plain.
    var tap: (Int, AppItem, AnyView) -> AnyView = { _, app, label in AnyView(Link(destination: app.launchURL) { label }) }

    static func capacity(_ shape: Shape, clock: Bool) -> Int {
        switch shape {
        case .medium: clock ? 4 : 8
        case .large: clock ? 7 : 8
        case .tall: 11
        }
    }

    var body: some View {
        let shown = Array(apps.prefix(Self.capacity(shape, clock: showClock)))
        Group {
            if shown.isEmpty {
                Text("在快捷跳转里添加应用").font(.headline).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if shape == .medium {
                HStack(alignment: .top, spacing: 20) {
                    if showClock {
                        VStack(alignment: side, spacing: 2) {
                            time(30)
                            line(gregorianText)
                            line(lunarText)
                            if let weather = extras.weather { line(cased(weather)) }
                            Spacer(minLength: 0)
                            event
                        }
                    }
                    list(shown.prefix(4), from: 0)
                    if shown.count > 4 { list(shown.dropFirst(4), from: 4) }
                }
            } else {
                VStack(alignment: side, spacing: 0) {
                    if showClock {
                        time(headerSize)
                        line([dateText, extras.weather.map(cased)].compactMap(\.self).joined(separator: "  ·  "))
                            .padding(.bottom, 14)
                    }
                    list(shown[...], from: 0)
                    event.padding(.top, 8)
                }
            }
        }
        .foregroundStyle(ink)
        .fontDesign(design)
        .fontWidth(look.face == .narrow ? .condensed : .standard)
        .shadow(color: glow, radius: 1)
        .shadow(color: glow, radius: 7)
    }

    // MARK: Around the list. The system keeps the time up to date by itself. Never give that text a fixedSize():
    // widgets can't measure live text that way, and the whole widget fails to draw.

    private func time(_ size: CGFloat) -> some View {
        // Seconds, self-running: a timer text counting up from midnight reads as HH:MM:SS and the
        // system ticks it every second by itself, in the widget too, with no timeline budget spent.
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return Text(timerInterval: start...end, countsDown: false, showsHours: true)
            .font(.system(size: size, weight: weight)).monospacedDigit().tracking(-size * 0.02)
            .lineLimit(1).multilineTextAlignment(textSide)
            .frame(maxWidth: .infinity, alignment: frameSide)
    }

    private var gregorianText: String {
        let c = Calendar.current.dateComponents([.month, .day, .weekday], from: day)
        let weekday = ["日", "一", "二", "三", "四", "五", "六"][(c.weekday ?? 1) - 1]
        return "\(c.month ?? 1)月\(c.day ?? 1)日 星期\(weekday)"
    }

    private var lunarText: String {
        let c = Calendar(identifier: .chinese).dateComponents([.month, .day, .isLeapMonth], from: day)
        let months = ["正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "冬月", "腊月"]
        let days = ["初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
                    "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
                    "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"]
        let month = months[min(max((c.month ?? 1) - 1, 0), 11)]
        let dayName = days[min(max((c.day ?? 1) - 1, 0), 29)]
        return "农历\(c.isLeapMonth == true ? "闰" : "")\(month)\(dayName)"
    }

    private var dateText: String { gregorianText + "  ·  " + lunarText }

    private func line(_ text: String) -> some View {
        Text(text).font(.system(size: 15, weight: .medium)).lineLimit(1)
    }

    @ViewBuilder private var event: some View {
        if let event = extras.event {
            HStack(spacing: 6) {
                Text(event.start, format: .dateTime.hour().minute()).monospacedDigit().lineLimit(1).layoutPriority(1)
                Text(cased(event.title)).lineLimit(1)
            }
            .font(.system(size: 15, weight: .medium))
        }
    }

    // MARK: The list

    private var headerSize: CGFloat { shape == .tall ? 50 : 42 }

    /// The height of a row and the largest text that fits both it and the width. All names share one size.
    private func fit(_ shown: ArraySlice<AppItem>) -> (row: CGFloat, font: CGFloat) {
        var height = canvas.height
        var width = canvas.width
        if shape == .medium {
            width = (width - 20) / 2
        } else {
            if showClock { height -= headerSize * 1.2 + 18 + 14 }
            if extras.event != nil { height -= 26 }
        }
        let row = min(height / CGFloat(shape == .medium ? 4 : max(shown.count, 1)), 84)
        let longest = CGFloat(shown.map(\.name.count).max() ?? 1)
        return (row, min(row * 0.74, width / (longest * 0.6), 50) * scale)
    }


    /// Every row is the same height and tappable across its full width.
    private func list(_ apps: ArraySlice<AppItem>, from first: Int) -> some View {
        let fit = fit(apps)
        return VStack(spacing: 0) {
            ForEach(Array(apps.enumerated()), id: \.element.id) { offset, app in
                tap(first + offset, app, AnyView(
                    Text(cased(app.name))
                        .font(.system(size: fit.font, weight: weight)).tracking(-fit.font * 0.015)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, maxHeight: fit.row, alignment: frameSide)
                        .contentShape(Rectangle())
                ))
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: Look

    private func cased(_ text: String) -> String { look.lowercase ? text.lowercased() : text }
    private var ink: Color { look.ink == .white ? .white : .black }
    private var glow: Color {
        if flat { return .clear }
        return look.ink == .white ? .black.opacity(0.35) : .white.opacity(0.35)
    }
    private var scale: CGFloat { [.small: 0.76, .medium: 0.88, .large: 1][look.size]! }
    private var weight: Font.Weight { [.light: .light, .regular: .regular, .semibold: .semibold][look.weight]! }
    private var design: Font.Design {
        [.plain: .default, .narrow: .default, .round: .rounded, .serif: .serif, .mono: .monospaced][look.face]!
    }
    private var side: HorizontalAlignment { [.left: .leading, .centre: .center, .right: .trailing][look.side]! }
    private var frameSide: Alignment { Alignment(horizontal: side, vertical: .center) }
    private var textSide: TextAlignment { [.left: .leading, .centre: .center, .right: .trailing][look.side]! }
}
