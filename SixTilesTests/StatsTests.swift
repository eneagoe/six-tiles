import Foundation
import Testing
@testable import SixTiles

private let utc: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()
private let noon = Date(timeIntervalSince1970: 1_765_540_800) // 2025-12-12 12:00 UTC

private let orderLock = NSLock()
private var order = 0
/// Each call gets a strictly later timestamp (within its day) than the previous one.
private func rec(_ outcome: Outcome, seconds: Double = 20, overtime: Bool = false, large: Int = 1,
                 daysAgo: Int = 0, solvable: Bool? = nil) -> AttemptRecord {
    let sequence = orderLock.withLock { order += 1; return order }
    let date = noon.addingTimeInterval(Double(-daysAgo * 86_400) + Double(sequence))
    return AttemptRecord(date: date, target: 500, tiles: [100, 1, 2, 3, 4, 5], largeCount: large,
                         expression: "", outcome: outcome, tries: 1, seconds: seconds, overtime: overtime,
                         timeLimit: 30, bestOffBy: nil, solvable: solvable)
}

@Test func emptySummary() {
    let s = Stats.summary([])
    #expect(s.played == 0)
    #expect(s.exactPercent == nil)
    #expect(Stats.sessionLine(s) == "Today: no puzzles yet")
}

@Test func abandonedExcludedFromPercent() {
    let s = Stats.summary([rec(.exact), rec(.gaveUp), rec(.abandoned)])
    #expect(s.played == 3)
    #expect(s.decided == 2)
    #expect(s.exactPercent == 50)
}

@Test func inTimePercent() {
    let s = Stats.summary([rec(.exact), rec(.exact, overtime: true), rec(.gaveUp)])
    #expect(s.exactPercent == 67)
    #expect(s.inTimePercent == 33)
}

@Test func averageOnlyOfExact() {
    let s = Stats.summary([rec(.exact, seconds: 20), rec(.exact, seconds: 31), rec(.gaveUp, seconds: 90)])
    #expect(s.averageExactSeconds == 26)
}

@Test func streaks() {
    let s = Stats.summary([rec(.exact), rec(.exact), rec(.gaveUp), rec(.exact), rec(.abandoned), rec(.exact)])
    #expect(s.currentStreak == 2)
    #expect(s.bestStreak == 2)
}

@Test func streaksUseDateOrder() {
    let s = Stats.summary([rec(.exact), rec(.gaveUp, daysAgo: 1), rec(.exact, daysAgo: 2)].reversed())
    #expect(s.currentStreak == 1)
}

@Test func byLargeHasAllKeys() {
    #expect(Stats.byLargeCount([]).keys.sorted() == [0, 1, 2, 3, 4])
    #expect(Stats.byLargeCount([rec(.exact, large: 3)])[3]?.exact == 1)
}

@Test func sinceWindow() {
    let records = [rec(.exact, daysAgo: 0), rec(.exact, daysAgo: 6), rec(.exact, daysAgo: 7)]
    #expect(Stats.since(days: 7, records, now: noon, calendar: utc).count == 2)
    #expect(Stats.today(records, now: noon, calendar: utc).count == 1)
}

@Test func sessionLineFormat() {
    let s = StatsSummary(played: 12, exact: 8, exactInTime: 8, decided: 12, exactPercent: 67, inTimePercent: 67,
                         averageExactSeconds: 24, currentStreak: 0, bestStreak: 0)
    #expect(Stats.sessionLine(s) == "Today: 12 played · 8 exact (67%) · avg 24s")
    let noExact = StatsSummary(played: 1, exact: 0, exactInTime: 0, decided: 0, exactPercent: nil, inTimePercent: nil,
                               averageExactSeconds: nil, currentStreak: 0, bestStreak: 0)
    #expect(Stats.sessionLine(noExact) == "Today: 1 played · 0 exact")
}

@Test func impossibleExcludedFromDecided() {
    let s = Stats.summary([rec(.gaveUp, solvable: false), rec(.exact, solvable: true)])
    #expect(s.decided == 1)
    #expect(s.exactPercent == 100)
    #expect(s.played == 2)
}
