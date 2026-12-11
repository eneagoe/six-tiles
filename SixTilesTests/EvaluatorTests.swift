import Testing
@testable import SixTiles

/// Turns "( 100 + 4 ) * 7" into tokens, mapping each number to the first unused tile index with that value.
func tokens(_ source: String, tiles: [Int]) -> [Token] {
    var used = Set<Int>()
    return source.split(separator: " ").map { piece -> Token in
        switch piece {
        case "(": return .open
        case ")": return .close
        case "+": return .op(.add)
        case "-": return .op(.subtract)
        case "*": return .op(.multiply)
        case "/": return .op(.divide)
        default:
            let value = Int(piece)!
            let index = tiles.indices.first { tiles[$0] == value && !used.contains($0) }!
            used.insert(index)
            return .tile(index)
        }
    }
}

private let standard = [100, 4, 7, 3, 9, 1]
private func eval(_ s: String, _ tiles: [Int] = standard) -> CheckResult {
    Evaluator.evaluate(tokens(s, tiles: tiles), tiles: tiles)
}

@Test func simpleValue() { #expect(eval("( 100 + 4 ) * 7 - 3") == .value(725)) }
@Test func precedence() { #expect(eval("3 + 4 * 7") == .value(31)) }
@Test func leftAssociative() { #expect(eval("100 / 4 * 3") == .value(75)) }

@Test func intermediateNegative() {
    #expect(eval("3 - 9 + 100") == .violation(.notPositive(3, 9, range: 0..<3)))
}

@Test func zeroIsNotPositive() {
    #expect(eval("100 - 4 * 25", [100, 4, 25, 7, 3, 1]) == .violation(.notPositive(100, 100, range: 0..<5)))
}

@Test func inexactDivision() {
    let result = eval("7 / 3")
    #expect(result == .violation(.notWhole(7, 3, range: 0..<3)))
    if case .violation(let v) = result { #expect(v.message == "7 ÷ 3 is not a whole number") }
    #expect(RuleViolation.notPositive(3, 8, range: 0..<3).message == "3 − 8 is not positive")
}

@Test func parenthesisedRange() {
    #expect(eval("1 + ( 7 - 9 )") == .violation(.notPositive(7, 9, range: 2..<7)))
}

@Test func incomplete() {
    #expect(Evaluator.evaluate([], tiles: standard) == .incomplete)
    #expect(eval("100 +") == .incomplete)
    #expect(eval("(") == .incomplete)
}

@Test func missingClose() { #expect(eval("( ( 100 + 4 ) * 7") == .missingClose(openIndex: 0)) }
@Test func singleTile() { #expect(eval("100") == .value(100)) }

@Test func nestedParenthesisedRange() {
    #expect(eval("( ( 7 - 9 ) )") == .violation(.notPositive(7, 9, range: 0..<7)))
}
