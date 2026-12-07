import Foundation

struct DayTotal: Codable, Equatable, Identifiable, Sendable {
    var date: Date
    var steps: Int
    var id: Date { date }
}

/// Everything the Today screen and the widgets show, for one day.
struct Snapshot: Codable, Equatable, Sendable {
    var date: Date
    var steps: Int
    var meters: Double
    var kcal: Double
    var bpm: Int?
    /// Steps per hour, 24 entries.
    var hours: [Int]
    /// The last seven days, oldest first; the last entry is today.
    var week: [DayTotal]
    /// Highest daily total in the past year.
    var best: Int

    var average: Int { week.isEmpty ? 0 : week.reduce(0) { $0 + $1.steps } / week.count }

    func goalsMet(_ goal: Int) -> Int { week.filter { $0.steps >= goal }.count }

    static func empty(for now: Date = .now) -> Snapshot {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        let week = (0..<7).reversed().map { DayTotal(date: cal.date(byAdding: .day, value: -$0, to: start) ?? start, steps: 0) }
        return Snapshot(date: start, steps: 0, meters: 0, kcal: 0, bpm: nil, hours: Array(repeating: 0, count: 24), week: week, best: 0)
    }

    /// A cached snapshot carried into a new day: today starts at zero and the
    /// week keeps whatever totals it already had for the days still in range.
    func rolled(to now: Date = .now) -> Snapshot {
        let cal = Calendar.current
        guard !cal.isDate(date, inSameDayAs: now) else { return self }
        var next = Snapshot.empty(for: now)
        let known = Dictionary(week.map { ($0.date, $0.steps) }, uniquingKeysWith: { a, _ in a })
        next.week = next.week.map { DayTotal(date: $0.date, steps: known[$0.date] ?? 0) }
        next.best = best
        return next
    }

    static let sample: Snapshot = {
        var s = Snapshot.empty()
        s.steps = 8432
        s.meters = 6100
        s.kcal = 284
        s.bpm = 72
        s.hours = [0, 0, 0, 0, 0, 0, 180, 720, 1310, 460, 260, 330, 980, 590, 200, 260, 390, 1180, 0, 0, 0, 0, 0, 0]
        let totals = [6120, 11204, 7487, 4310, 9612, 10480, 8432]
        s.week = zip(s.week, totals).map { DayTotal(date: $0.date, steps: $1) }
        s.best = 11204
        return s
    }()
}

/// Shared between the app and the widget extension through the App Group.
enum Store {
    /// The App Group id, set per developer through the `APP_GROUP` build setting.
    static let group = Bundle.main.object(forInfoDictionaryKey: "AppGroup") as? String ?? ""
    static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }

    static var goal: Int {
        get {
            let g = defaults.integer(forKey: "goal")
            return g == 0 ? 10_000 : g
        }
        set { defaults.set(newValue, forKey: "goal") }
    }

    static func load() -> Snapshot? {
        guard let data = defaults.data(forKey: "snapshot") else { return nil }
        return try? JSONDecoder().decode(Snapshot.self, from: data)
    }

    static func save(_ snapshot: Snapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: "snapshot")
        defaults.set(Date.now, forKey: "savedAt")
    }

    /// When Health was last read successfully.
    static var savedAt: Date? { defaults.object(forKey: "savedAt") as? Date }
}
