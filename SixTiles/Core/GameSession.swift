import Foundation
import Observation

enum Outcome: String {
    case exact, gaveUp, abandoned
}

struct AttemptRecord: Equatable {
    var date: Date
    var target: Int
    var tiles: [Int]
    var largeCount: Int
    var expression: String
    var outcome: Outcome
    var tries: Int
    var seconds: Double
    var overtime: Bool
    var timeLimit: Int?
    var bestOffBy: Int?
    var solvable: Bool?
}

protocol AttemptSink: AnyObject {
    func record(_ attempt: AttemptRecord)
}

enum Feedback: Equatable {
    case incomplete
    case missingClose(openIndex: Int)
    case violation(RuleViolation)
    case offBy(value: Int, by: Int, points: Int)
    case exact(value: Int, seconds: Double, overtime: Bool)
    case gaveUp
    case possible(SolverResult)
    case solution(SolverResult)
}

/// The game state machine: dealing, expression entry, checking, clock and recording.
@Observable
final class GameSession {
    private(set) var phase: Phase = .choosingMix
    private(set) var target: Int = 0
    private(set) var puzzle: Puzzle?
    private(set) var builder = ExpressionBuilder(tiles: [])
    private(set) var tries = 0
    private(set) var feedback: Feedback?
    private(set) var rejectCount = 0
    private(set) var startedAt: Date?
    private(set) var finishedAt: Date?
    private(set) var activeTimeLimit: Int?
    private(set) var lastLarge: Int?
    private var bestOffBy: Int?

    @ObservationIgnored private let sink: AttemptSink?
    @ObservationIgnored private let timeLimit: () -> Int?
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var rng: AnyRandom
    @ObservationIgnored private let onlySolvable: () -> Bool
    @ObservationIgnored private var solved: (puzzle: Puzzle, result: SolverResult)?

    /// Draws per target before giving up on it when only solvable deals are wanted.
    static let solvableDrawsPerTarget = 50

    init(sink: AttemptSink?, timeLimit: @escaping () -> Int?, now: @escaping () -> Date = Date.init,
         rng: AnyRandom = AnyRandom(SystemRandomNumberGenerator()), onlySolvable: @escaping () -> Bool = { false }) {
        self.sink = sink
        self.timeLimit = timeLimit
        self.now = now
        self.rng = rng
        self.onlySolvable = onlySolvable
        target = Dealer.drawTarget(using: &self.rng)
    }

    /// Seconds since the deal; frozen once the puzzle is finished.
    func elapsed(at date: Date) -> TimeInterval {
        guard let startedAt else { return 0 }
        return (finishedAt ?? date).timeIntervalSince(startedAt)
    }

    /// Seconds left (negative once overtime), or nil when the clock is off.
    func remaining(at date: Date) -> TimeInterval? {
        activeTimeLimit.map { Double($0) - elapsed(at: date) }
    }

    func perform(_ command: Command) {
        switch (phase, command) {
        case (.choosingMix, .deal(let large)):
            deal(large: large)
        case (.finished, .deal(let large)):
            target = Dealer.drawTarget(using: &rng)
            deal(large: large)
        case (.finished, .next):
            if let lastLarge {
                target = Dealer.drawTarget(using: &rng)
                deal(large: lastLarge)
            }
        case (_, .newPuzzle):
            abandonIfPlaying()
            target = Dealer.drawTarget(using: &rng)
            puzzle = nil
            builder = ExpressionBuilder(tiles: [])
            feedback = nil
            startedAt = nil
            finishedAt = nil
            phase = .choosingMix
        case (.playing, .token(let token)):
            edit { $0.append(token) }
        case (.playing, .delete):
            edit { $0.deleteLast() }
        case (.playing, .clear):
            edit { $0.clear() }
        case (.playing, .undo):
            edit { $0.undo() }
        case (.playing, .redo):
            edit { $0.redo() }
        case (.playing, .check):
            check()
        case (.playing, .giveUp):
            feedback = .gaveUp
            finish(.gaveUp)
        case (.playing, .possible):
            if let result = solverResult() { feedback = .possible(result) }
        case (.playing, .showSolution):
            // Revealing the answer ends the puzzle as given up, so it can't be typed in as an exact solve.
            guard let result = solverResult() else { break }
            finish(.gaveUp)
            feedback = .solution(result)
        case (.finished, .showSolution):
            if let result = solverResult() { feedback = .solution(result) }
        default:
            break
        }
    }

    func abandonIfPlaying() {
        guard phase == .playing else { return }
        finish(.abandoned)
    }

    /// Starts play on a fixed puzzle (tests only).
    func setPuzzleForTesting(_ fixed: Puzzle) {
        target = fixed.target
        start(fixed)
    }

    private func deal(large: Int) {
        lastLarge = large
        var tiles = Dealer.dealTiles(large: large, using: &rng)
        if onlySolvable() {
            var draws = 1
            while Solver.solve(tiles: tiles, target: target).solution == nil {
                if draws == Self.solvableDrawsPerTarget {
                    target = Dealer.drawTarget(using: &rng)
                    draws = 0
                }
                tiles = Dealer.dealTiles(large: large, using: &rng)
                draws += 1
            }
        }
        start(Puzzle(target: target, tiles: tiles, largeCount: large))
    }

    /// The solver's answer for the current puzzle, computed once per puzzle.
    private func solverResult() -> SolverResult? {
        guard let puzzle else { return nil }
        if let solved, solved.puzzle == puzzle { return solved.result }
        let result = Solver.solve(tiles: puzzle.tiles, target: puzzle.target)
        solved = (puzzle, result)
        return result
    }

    private func start(_ newPuzzle: Puzzle) {
        puzzle = newPuzzle
        builder = ExpressionBuilder(tiles: newPuzzle.tiles)
        tries = 0
        bestOffBy = nil
        feedback = nil
        startedAt = now()
        finishedAt = nil
        let limit = timeLimit()
        activeTimeLimit = (limit ?? 0) > 0 ? limit : nil
        phase = .playing
    }

    private func edit(_ change: (inout ExpressionBuilder) -> Bool) {
        if change(&builder) {
            feedback = nil
        } else {
            rejectCount += 1
        }
    }

    private func check() {
        switch Evaluator.evaluate(builder.tokens, tiles: builder.tiles) {
        case .incomplete:
            feedback = .incomplete
        case .missingClose(let index):
            feedback = .missingClose(openIndex: index)
        case .violation(let violation):
            tries += 1
            feedback = .violation(violation)
        case .value(let value):
            tries += 1
            let off = abs(value - target)
            bestOffBy = min(bestOffBy ?? off, off)
            if off == 0 {
                let seconds = elapsed(at: now())
                let overtime = activeTimeLimit.map { seconds > Double($0) } ?? false
                feedback = .exact(value: value, seconds: seconds, overtime: overtime)
                finish(.exact)
            } else {
                feedback = .offBy(value: value, by: off, points: Scoring.points(value: value, target: target))
            }
        }
    }

    private func finish(_ outcome: Outcome) {
        let end = now()
        let seconds = elapsed(at: end)
        finishedAt = end
        phase = .finished
        guard let puzzle else { return }
        let solvable = outcome == .exact ? true : solverResult()?.solution != nil
        sink?.record(AttemptRecord(
            date: end, target: puzzle.target, tiles: puzzle.tiles, largeCount: puzzle.largeCount,
            expression: builder.text, outcome: outcome, tries: tries, seconds: seconds,
            overtime: outcome == .exact && activeTimeLimit.map { seconds > Double($0) } == true,
            timeLimit: activeTimeLimit, bestOffBy: bestOffBy, solvable: solvable))
    }
}
