import Foundation

struct StatsSummary: Equatable {
    var played: Int
    var exact: Int
    var exactInTime: Int
    var decided: Int
    var exactPercent: Int?
    var inTimePercent: Int?
    var averageExactSeconds: Int?
    var currentStreak: Int
    var bestStreak: Int
}

enum Stats {
    static func summary(_ records: [AttemptRecord]) -> StatsSummary {
        let decided = records.filter(isDecided).sorted { $0.date < $1.date }
        let exact = decided.filter { $0.outcome == .exact }
        let inTime = exact.filter { !$0.overtime }

        var current = 0, best = 0
        for record in decided {
            current = record.outcome == .exact ? current + 1 : 0
            best = max(best, current)
        }

        func percent(_ part: Int) -> Int? {
            decided.isEmpty ? nil : Int((Double(part) * 100 / Double(decided.count)).rounded())
        }
        let average = exact.isEmpty ? nil
            : Int((exact.map(\.seconds).reduce(0, +) / Double(exact.count)).rounded())

        return StatsSummary(played: records.count, exact: exact.count, exactInTime: inTime.count,
                            decided: decided.count, exactPercent: percent(exact.count),
                            inTimePercent: percent(inTime.count), averageExactSeconds: average,
                            currentStreak: current, bestStreak: best)
    }

    static func byLargeCount(_ records: [AttemptRecord]) -> [Int: StatsSummary] {
        Dictionary(uniqueKeysWithValues: (0...4).map { n in
            (n, summary(records.filter { $0.largeCount == n }))
        })
    }

    /// Records from the start of the day `days − 1` days before `now` onwards.
    static func since(days: Int, _ records: [AttemptRecord], now: Date, calendar: Calendar) -> [AttemptRecord] {
        let startOfToday = calendar.startOfDay(for: now)
        guard let cutoff = calendar.date(byAdding: .day, value: -(days - 1), to: startOfToday) else { return records }
        return records.filter { $0.date >= cutoff }
    }

    static func today(_ records: [AttemptRecord], now: Date, calendar: Calendar) -> [AttemptRecord] {
        since(days: 1, records, now: now, calendar: calendar)
    }

    static func sessionLine(_ summary: StatsSummary) -> String {
        guard summary.played > 0 else { return "Today: no puzzles yet" }
        var line = "Today: \(summary.played) played · \(summary.exact) exact"
        if let percent = summary.exactPercent { line += " (\(percent)%)" }
        if let average = summary.averageExactSeconds { line += " · avg \(average)s" }
        return line
    }

    private static func isDecided(_ record: AttemptRecord) -> Bool {
        record.outcome != .abandoned && record.solvable != false
    }
}
