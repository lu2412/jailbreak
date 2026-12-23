// 日历小组件（v3.38 新增，启动器 launcher 不动）：左日期+农历+节假日倒计时，
// 右整月日历（周一开头、周末红字、今天红圈），样式照用户给的「今历」照片。
// 透明背景与启动器一致：Transparent.m 对整个扩展无差别生效，新 kind 自动覆盖。
import SwiftUI
import WidgetKit

struct CalendarEntry: TimelineEntry {
    var date = Date.now
    var look = Look()
}

struct CalendarProvider: TimelineProvider {
    func placeholder(in context: Context) -> CalendarEntry { CalendarEntry(look: Library.load().look) }
    func getSnapshot(in context: Context, completion: @escaping (CalendarEntry) -> Void) {
        completion(CalendarEntry(look: Library.load().look))
    }
    /// 今天加接下来两个午夜，换日/换月/倒计时减一都靠午夜 entry，之后 atEnd 续排。
    func getTimeline(in context: Context, completion: @escaping (Timeline<CalendarEntry>) -> Void) {
        let look = Library.load().look
        let today = Calendar.current.startOfDay(for: .now)
        let entries = [CalendarEntry(look: look)] + (1...2).compactMap {
            Calendar.current.date(byAdding: .day, value: $0, to: today)
        }.map { CalendarEntry(date: $0, look: look) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

/// 法定节假日倒计时：只算节日当天，不算调休放假安排。
/// 固定日期直接取；农历节日用系统 Chinese calendar 按农历年月日换算，不写死年份表；
/// 清明用节气近似公式（21 世纪：[Y*0.2422+4.81]-[Y/4]，Y 为年份后两位），
/// 个别年份可能差一天，属近似。
enum Holidays {
    struct Day { let name: String; let date: Date }

    /// 最近一个还没过的节日（今天就是节日时 days 为 0）。同日多个节日名字并列。
    static func next(from day: Date) -> (names: String, days: Int)? {
        let cal = Calendar.current
        let today = cal.startOfDay(for: day)
        var all: [Day] = []
        let year = cal.component(.year, from: today)
        for y in (year - 1)...(year + 1) {
            for (name, month, d) in [("元旦", 1, 1), ("劳动节", 5, 1), ("国庆", 10, 1)] {
                if let date = cal.date(from: DateComponents(year: y, month: month, day: d)) {
                    all.append(Day(name: name, date: date))
                }
            }
            // 清明近似：4 月 4/5 日
            let yy = y % 100
            let qingming = Int(Double(yy) * 0.2422 + 4.81) - yy / 4
            if let date = cal.date(from: DateComponents(year: y, month: 4, day: qingming)) {
                all.append(Day(name: "清明", date: date))
            }
        }
        // 农历节日：以今天的农历年为基准，前后各一年换算，足够覆盖最近一个
        let lunar = Calendar(identifier: .chinese)
        let lunarYear = lunar.component(.year, from: today)
        for y in (lunarYear - 1)...(lunarYear + 1) {
            for (name, month, d) in [("春节", 1, 1), ("端午", 5, 5), ("中秋", 8, 15)] {
                var c = DateComponents(year: y, month: month, day: d)
                c.isLeapMonth = false
                if let date = lunar.date(from: c) {
                    all.append(Day(name: name, date: cal.startOfDay(for: date)))
                }
            }
        }
        let upcoming = all.filter { $0.date >= today }.sorted { $0.date < $1.date }
        guard let first = upcoming.first else { return nil }
        let names = upcoming.filter { $0.date == first.date }.map(\.name).joined(separator: "、")
        let days = cal.dateComponents([.day], from: today, to: first.date).day ?? 0
        return (names, days)
    }
}

struct CalendarWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode
    let entry: CalendarEntry

    private var look: Look { entry.look }
    private var ink: Color { look.ink == .white ? .white : .black }
    private var flat: Bool { mode != .fullColor }
    private var glow: Color {
        if flat { return .clear }
        return look.ink == .white ? .black.opacity(0.35) : .white.opacity(0.35)
    }
    private var weight: Font.Weight { [.light: .light, .regular: .regular, .semibold: .semibold][look.weight]! }
    private var design: Font.Design {
        [.plain: .default, .narrow: .default, .round: .rounded, .serif: .serif, .mono: .monospaced][look.face]!
    }

    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .top, spacing: 14) {
                left(width: geo.size.width * 0.48)
                Divider().overlay(ink.opacity(0.4))
                monthGrid
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .foregroundStyle(ink)
        .fontDesign(design)
        .shadow(color: glow, radius: 1)
        .shadow(color: glow, radius: 7)
        .unredacted()
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(URL(string: "calshow://")) // 点按开系统日历
    }

    // MARK: 左侧：日期、农历、节假日倒计时

    /// 方案一简约风（v3.41，用户设计图）：大号日期＋周几胶囊 / 农历与带秒时间同行 /
    /// 细横线 / 日历图标＋距离节日＋大号天数。
    private func left(width: CGFloat) -> some View {
        let big = family != .systemMedium
        return VStack(alignment: .leading, spacing: big ? 8 : 5) {
            HStack(alignment: .center, spacing: big ? 8 : 6) {
                Text(dateText)
                    .font(.system(size: big ? 30 : 23, weight: .bold))
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(weekdayText)
                    .font(.system(size: big ? 14 : 12, weight: .semibold))
                    .padding(.horizontal, big ? 10 : 8).padding(.vertical, 3)
                    .background(Capsule().fill(ink.opacity(0.22)))
                    .lineLimit(1).fixedSize()
            }
            HStack(alignment: .firstTextBaseline, spacing: big ? 10 : 8) {
                Text(lunarText)
                    .font(.system(size: big ? 16 : 13, weight: .medium)).opacity(0.9)
                    .lineLimit(1).minimumScaleFactor(0.7)
                secondsText(size: big ? 16 : 13).opacity(0.85)
            }
            Rectangle().fill(ink.opacity(0.35)).frame(height: 0.5)
                .padding(.vertical, big ? 2 : 1)
            if let next = Holidays.next(from: entry.date) {
                HStack(alignment: .bottom, spacing: big ? 6 : 4) {
                    Image(systemName: "calendar")
                        .font(.system(size: big ? 19 : 15, weight: .medium))
                        .padding(.bottom, big ? 5 : 4)
                    if next.days == 0 {
                        Text("今天是\(next.names)")
                            .font(.system(size: big ? 20 : 16, weight: weight))
                            .lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.bottom, big ? 3 : 2)
                    } else {
                        Text("距离\(next.names)")
                            .font(.system(size: big ? 17 : 14, weight: .medium)).opacity(0.9)
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .padding(.bottom, big ? 6 : 4)
                        Text("\(next.days)")
                            .font(.system(size: big ? 38 : 29, weight: .bold)).monospacedDigit()
                            .layoutPriority(1)
                        Text("天").font(.system(size: big ? 16 : 13, weight: .medium))
                            .padding(.bottom, big ? 5 : 3)
                    }
                }
            }
        }
        // 中尺寸左边顶部与右边星期行拉齐（星期字在格内居中，左边下移少许对齐字顶）；
        // 大尺寸左边内容明显短于日历，整体垂直居中，避免上下两组被拉开。
        .padding(.top, big ? 0 : 4)
        .frame(width: width)
        .frame(maxHeight: .infinity, alignment: big ? .leading : .topLeading)
    }

    /// 带秒时间：从午夜起算的计时文本读作 HH:MM:SS，系统每秒自走，不耗 timeline。
    /// 不给 fixedSize，widget 量不了活文本（启动器同法实证）。
    private func secondsText(size: CGFloat) -> some View {
        let start = Calendar.current.startOfDay(for: entry.date)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        return Text(timerInterval: start...end, countsDown: false, showsHours: true)
            .font(.system(size: size, weight: weight)).monospacedDigit().tracking(-size * 0.02)
            .lineLimit(1)
    }

    private var dateText: String {
        let c = Calendar.current.dateComponents([.month, .day], from: entry.date)
        return "\(c.month ?? 1)月\(c.day ?? 1)日"
    }

    private var weekdayText: String {
        let weekday = Calendar.current.component(.weekday, from: entry.date)
        return "周" + ["日", "一", "二", "三", "四", "五", "六"][weekday - 1]
    }

    private var lunarText: String {
        let c = Calendar(identifier: .chinese).dateComponents([.month, .day, .isLeapMonth], from: entry.date)
        let months = ["正月", "二月", "三月", "四月", "五月", "六月", "七月", "八月", "九月", "十月", "冬月", "腊月"]
        let days = ["初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
                    "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
                    "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"]
        let month = months[min(max((c.month ?? 1) - 1, 0), 11)]
        let dayName = days[min(max((c.day ?? 1) - 1, 0), 29)]
        return "农历\(c.isLeapMonth == true ? "闰" : "")\(month)\(dayName)"
    }

    // MARK: 右侧：整月日历，周一开头，周末红字，今天红圈白字

    private var monthGrid: some View {
        let cal = Calendar.current
        let first = cal.date(from: cal.dateComponents([.year, .month], from: entry.date)) ?? entry.date
        let dayCount = cal.range(of: .day, in: .month, for: entry.date)?.count ?? 30
        // weekday: 1=周日…7=周六；换成周一开头的位置 0…6
        let lead = (cal.component(.weekday, from: first) + 5) % 7
        let today = cal.component(.day, from: entry.date)
        let rows = (lead + dayCount + 6) / 7
        return GeometryReader { geo in
            let cellW = geo.size.width / 7
            let cellH = geo.size.height / CGFloat(rows + 1) // 表头加周行
            let font = min(cellW, cellH) * 0.58
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(Array(["一", "二", "三", "四", "五", "六", "日"].enumerated()), id: \.offset) { i, name in
                        Text(name)
                            .font(.system(size: font * 0.85, weight: .medium))
                            .foregroundStyle(i >= 5 ? Color.red : ink.opacity(0.7))
                            .frame(width: cellW, height: cellH)
                    }
                }
                ForEach(0..<rows, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { col in
                            cell(day: row * 7 + col - lead + 1, count: dayCount, today: today,
                                 weekend: col >= 5, size: min(cellW, cellH), font: font)
                                .frame(width: cellW, height: cellH)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func cell(day: Int, count: Int, today: Int, weekend: Bool, size: CGFloat, font: CGFloat) -> some View {
        if day < 1 || day > count {
            Color.clear
        } else if day == today {
            Text("\(day)")
                .font(.system(size: font, weight: .semibold)).monospacedDigit()
                .foregroundStyle(.white)
                .frame(width: size * 0.92, height: size * 0.92)
                .background(Circle().fill(Color.red))
                .shadow(color: .clear, radius: 0)
        } else {
            Text("\(day)")
                .font(.system(size: font, weight: weight)).monospacedDigit()
                .foregroundStyle(weekend ? Color.red : ink)
        }
    }
}

struct CalendarWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "calendar", provider: CalendarProvider()) {
            CalendarWidgetView(entry: $0)
        }
        .configurationDisplayName("日历")
        .description("左边日期、农历和节假日倒计时，右边整月日历。")
        .supportedFamilies([.systemMedium, .systemLarge, .systemExtraLargePortrait])
    }
}
