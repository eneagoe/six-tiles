import Foundation
import Testing
@testable import SixTiles

final class RecordingSink: AttemptSink {
    var records: [AttemptRecord] = []
    func record(_ attempt: AttemptRecord) { records.append(attempt) }
}

final class TestClock {
    var now = Date(timeIntervalSince1970: 0)
    func advance(_ seconds: TimeInterval) { now += seconds }
}

private struct Harness {
    let session: GameSession
    let sink: RecordingSink
    let clock: TestClock
}

private func makeSession(limit: Int = 30, onlySolvable: Bool = false) -> Harness {
    let sink = RecordingSink(), clock = TestClock()
    let session = GameSession(sink: sink, timeLimit: { limit }, now: { clock.now },
                              rng: AnyRandom(SeededGenerator(seed: 7)), onlySolvable: { onlySolvable })
    return Harness(session: session, sink: sink, clock: clock)
}

/// Target 104 with tiles 100, 4, 7, 3, 9, 1.
private func makeFixedSession(limit: Int = 30) -> Harness {
    let h = makeSession(limit: limit)
    h.session.setPuzzleForTesting(Puzzle(target: 104, tiles: [100, 4, 7, 3, 9, 1], largeCount: 1))
    return h
}

private func type(_ session: GameSession, _ tokens: [Token]) {
    for t in tokens { session.perform(.token(t)) }
}

@Test func startsChoosingWithTargetInRange() {
    let h = makeSession()
    #expect(h.session.phase == .choosingMix)
    #expect((101...999).contains(h.session.target))
}

@Test func dealStartsPlaying() {
    let h = makeSession()
    h.clock.advance(5)
    h.session.perform(.deal(large: 2))
    #expect(h.session.phase == .playing)
    #expect(h.session.puzzle?.largeCount == 2)
    #expect(h.session.puzzle?.target == h.session.target)
    #expect(h.session.startedAt == h.clock.now)
}

@Test func rejectedKeyIncrementsRejectCount() {
    let h = makeFixedSession()
    h.session.perform(.token(.op(.add)))
    #expect(h.session.rejectCount == 1)
}

@Test func incompleteCheckIsNotATry() {
    let h = makeFixedSession()
    h.session.perform(.check)
    #expect(h.session.feedback == .incomplete)
    #expect(h.session.tries == 0)
}

@Test func violationCountsAsTry() {
    let h = makeFixedSession()
    type(h.session, [.tile(2), .op(.divide), .tile(3)])
    h.session.perform(.check)
    #expect(h.session.feedback == .violation(.notWhole(7, 3, range: 0..<3)))
    #expect(h.session.tries == 1)
}

@Test func exactFinishesAndRecords() {
    let h = makeFixedSession()
    h.clock.advance(12)
    type(h.session, [.tile(0), .op(.add), .tile(1)])
    h.session.perform(.check)
    #expect(h.session.phase == .finished)
    #expect(h.session.feedback == .exact(value: 104, seconds: 12, overtime: false))
    let record = h.sink.records.last
    #expect(record?.outcome == .exact)
    #expect(record?.tries == 1)
    #expect(record?.expression == "100 + 4")
    #expect(record?.seconds == 12)
    #expect(record?.bestOffBy == 0)
    #expect(record?.timeLimit == 30)
}

@Test func overtimeOnlyPastLimit() {
    let atLimit = makeFixedSession(limit: 30)
    atLimit.clock.advance(30)
    type(atLimit.session, [.tile(0), .op(.add), .tile(1)])
    atLimit.session.perform(.check)
    #expect(atLimit.sink.records.last?.overtime == false)

    let past = makeFixedSession(limit: 30)
    past.clock.advance(31)
    type(past.session, [.tile(0), .op(.add), .tile(1)])
    past.session.perform(.check)
    #expect(past.sink.records.last?.overtime == true)
}

@Test func clockOffNeverOvertime() {
    let h = makeFixedSession(limit: 0)
    h.clock.advance(500)
    type(h.session, [.tile(0), .op(.add), .tile(1)])
    h.session.perform(.check)
    #expect(h.sink.records.last?.overtime == false)
    #expect(h.sink.records.last?.timeLimit == nil)
    #expect(h.session.remaining(at: h.clock.now) == nil)
}

@Test func giveUpRecords() {
    let h = makeFixedSession()
    h.session.perform(.giveUp)
    #expect(h.session.phase == .finished)
    #expect(h.session.feedback == .gaveUp)
    #expect(h.sink.records.map(\.outcome) == [.gaveUp])
}

@Test func newPuzzleMidGameAbandonsOnce() {
    let h = makeFixedSession()
    h.session.perform(.newPuzzle)
    #expect(h.sink.records.map(\.outcome) == [.abandoned])
    #expect(h.session.phase == .choosingMix)
}

@Test func abandonAfterFinishRecordsNothing() {
    let h = makeFixedSession()
    h.session.perform(.giveUp)
    h.session.abandonIfPlaying()
    #expect(h.sink.records.count == 1)
}

@Test func nextReusesMix() {
    let h = makeSession()
    h.session.perform(.deal(large: 3))
    h.session.perform(.giveUp)
    h.clock.advance(40)
    h.session.perform(.next)
    #expect(h.session.phase == .playing)
    #expect(h.session.puzzle?.largeCount == 3)
    #expect(h.session.startedAt == h.clock.now)
}

@Test func bestOffByTracksClosest() {
    let h = makeFixedSession()
    type(h.session, [.tile(0), .op(.add), .tile(2)])   // 107, off by 3
    h.session.perform(.check)
    #expect(h.session.feedback == .offBy(value: 107, by: 3, points: 7))
    h.session.perform(.clear)
    type(h.session, [.tile(0), .op(.add), .tile(3)])   // 103, off by 1
    h.session.perform(.check)
    h.session.perform(.giveUp)
    #expect(h.sink.records.last?.bestOffBy == 1)
    #expect(h.sink.records.last?.tries == 2)
}

private func makeSession(puzzle: Puzzle) -> Harness {
    let h = makeSession()
    h.session.setPuzzleForTesting(puzzle)
    return h
}

@Test func possibleIsNotATry() {
    let h = makeSession(puzzle: Puzzle(target: 725, tiles: [100, 4, 7, 3, 9, 1], largeCount: 1))
    h.session.perform(.possible)
    guard case .possible(let result)? = h.session.feedback else {
        Issue.record("expected .possible feedback, got \(String(describing: h.session.feedback))")
        return
    }
    #expect(result.closest == 725)
    #expect(result.solution != nil)
    #expect(h.session.tries == 0)
    #expect(h.session.phase == .playing)
}

@Test func showSolutionWhilePlayingCountsAsGivingUp() {
    let h = makeFixedSession()
    h.session.perform(.showSolution)
    #expect(h.session.feedback == .solution(SolverResult(closest: 104, solution: "100 + 4")))
    #expect(h.session.phase == .finished)
    #expect(h.sink.records.map(\.outcome) == [.gaveUp])
    // Typing the revealed answer afterwards must not record an exact solve.
    type(h.session, [.tile(0), .op(.add), .tile(1)])
    h.session.perform(.check)
    #expect(h.sink.records.map(\.outcome) == [.gaveUp])
}

@Test func showSolutionAfterGivingUp() {
    let h = makeFixedSession()
    h.session.perform(.giveUp)
    h.session.perform(.showSolution)
    #expect(h.session.feedback == .solution(SolverResult(closest: 104, solution: "100 + 4")))
}

@Test func gaveUpRecordsSolvable() {
    let h = makeFixedSession()
    h.session.perform(.giveUp)
    #expect(h.sink.records.last?.solvable == true)
}

@Test func exactRecordsSolvable() {
    let h = makeFixedSession()
    type(h.session, [.tile(0), .op(.add), .tile(1)])
    h.session.perform(.check)
    #expect(h.sink.records.last?.solvable == true)
}

@Test func impossibleRecordedFalse() {
    let h = makeSession(puzzle: Puzzle(target: 999, tiles: [1, 1, 2, 2, 3, 3], largeCount: 0))
    h.session.perform(.giveUp)
    #expect(h.sink.records.last?.solvable == false)
}

@Test func onlySolvableDealsSolvable() {
    let h = makeSession(onlySolvable: true)
    for i in 0..<10 {
        h.session.perform(.deal(large: i % 2))   // 0 and 1 large: the mixes most often unsolvable
        let puzzle = h.session.puzzle!
        #expect(Solver.solve(tiles: puzzle.tiles, target: puzzle.target).solution != nil, "\(puzzle)")
        h.session.perform(.newPuzzle)
    }
}
