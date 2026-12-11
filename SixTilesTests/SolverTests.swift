import Foundation
import Testing
@testable import SixTiles

/// Converts a formatted solution such as "(5 + 3) × 2" to tokens over `tiles`.
private func solutionTokens(_ solution: String, tiles: [Int]) -> [Token] {
    let ascii = solution
        .replacingOccurrences(of: "(", with: "( ")
        .replacingOccurrences(of: ")", with: " )")
        .replacingOccurrences(of: Op.subtract.symbol, with: "-")
        .replacingOccurrences(of: Op.multiply.symbol, with: "*")
        .replacingOccurrences(of: Op.divide.symbol, with: "/")
    return tokens(ascii, tiles: tiles)
}

@Test func exactSimple() {
    let result = Solver.solve(tiles: [100, 4, 7, 3, 9, 1], target: 725)
    #expect(result.closest == 725)
    #expect(result.solution != nil)
}

@Test func solutionIsValid() {
    var rng = AnyRandom(SeededGenerator(seed: 99))
    var checked = 0
    for i in 0..<50 {
        let tiles = Dealer.dealTiles(large: i % 5, using: &rng)
        let target = Dealer.drawTarget(using: &rng)
        let result = Solver.solve(tiles: tiles, target: target)
        #expect((result.solution != nil) == (result.closest == target))
        if let solution = result.solution {
            #expect(Evaluator.evaluate(solutionTokens(solution, tiles: tiles), tiles: tiles) == .value(target),
                    "\(tiles) → \(target): \(solution)")
            checked += 1
        }
    }
    #expect(checked > 20)
}

@Test func fewestTiles() {
    #expect(Solver.solve(tiles: [100, 25, 1, 2, 3, 4], target: 125).solution == "100 + 25")
}

@Test func unreachable() {
    let result = Solver.solve(tiles: [1, 1, 2, 2, 3, 3], target: 999)
    #expect(result.solution == nil)
    #expect(result.closest < 999)
}

@Test func closestWhenImpossible() {
    #expect(Solver.solve(tiles: [1, 1, 1, 1, 1, 1], target: 101) == SolverResult(closest: 9, solution: nil))
}

@Test func minimalParentheses() {
    #expect(Solver.solve(tiles: [2, 3, 5], target: 16).solution == "(5 + 3) × 2")
}

@Test func fastEnough() {
    var rng = AnyRandom(SeededGenerator(seed: 5))
    let clock = ContinuousClock()
    let elapsed = clock.measure {
        for i in 0..<20 {
            let tiles = Dealer.dealTiles(large: i % 5, using: &rng)
            _ = Solver.solve(tiles: tiles, target: Dealer.drawTarget(using: &rng))
        }
    }
    #expect(elapsed < .seconds(10), "took \(elapsed)")
}

/// Naive reachable-value set (no pruning beyond memoisation) used to cross-check the solver.
private func reachable(_ values: [Int], memo: inout [[Int]: Set<Int>]) -> Set<Int> {
    let key = values.sorted()
    if let known = memo[key] { return known }
    var out = Set(values)
    for i in values.indices {
        for j in values.indices where i != j {
            let a = values[i], b = values[j]
            let rest = values.indices.filter { $0 != i && $0 != j }.map { values[$0] }
            var results = [a + b, a * b]
            if a > b { results.append(a - b) }
            if a % b == 0 { results.append(a / b) }
            for r in results { out.formUnion(reachable(rest + [r], memo: &memo)) }
        }
    }
    memo[key] = out
    return out
}

@Test func closestMatchesBruteForce() {
    var rng = AnyRandom(SeededGenerator(seed: 2024))
    for i in 0..<8 {
        let tiles = Dealer.dealTiles(large: i % 5, using: &rng)
        let target = Dealer.drawTarget(using: &rng)
        var memo: [[Int]: Set<Int>] = [:]
        let expected = reachable(tiles, memo: &memo).min { (abs($0 - target), $0) < (abs($1 - target), $1) }!
        #expect(Solver.solve(tiles: tiles, target: target).closest == expected, "\(tiles) → \(target)")
    }
    #expect(Solver.solve(tiles: [1, 2, 3, 4, 5, 6], target: 997).closest == 960)
}
