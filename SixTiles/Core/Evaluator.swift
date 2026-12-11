import Foundation

enum RuleViolation: Equatable, Error {
    /// `a ÷ b` with a remainder.
    case notWhole(Int, Int, range: Range<Int>)
    /// `a − b` with a result of zero or below.
    case notPositive(Int, Int, range: Range<Int>)

    var message: String {
        switch self {
        case let .notWhole(a, b, _): return "\(a) \(Op.divide.symbol) \(b) is not a whole number"
        case let .notPositive(a, b, _): return "\(a) \(Op.subtract.symbol) \(b) is not positive"
        }
    }

    func withRange(_ range: Range<Int>) -> RuleViolation {
        switch self {
        case let .notWhole(a, b, _): return .notWhole(a, b, range: range)
        case let .notPositive(a, b, _): return .notPositive(a, b, range: range)
        }
    }

    var range: Range<Int> {
        switch self {
        case let .notWhole(_, _, range), let .notPositive(_, _, range): return range
        }
    }
}

enum CheckResult: Equatable {
    case incomplete
    case missingClose(openIndex: Int)
    case violation(RuleViolation)
    case value(Int)
}

/// Evaluates token expressions under the strict rules: precedence, left-associativity,
/// and every intermediate result a positive whole number.
enum Evaluator {
    static func evaluate(_ tokens: [Token], tiles: [Int]) -> CheckResult {
        switch tokens.last {
        case nil, .op?, .open?: return .incomplete
        default: break
        }
        var openStack: [Int] = []
        for (i, token) in tokens.enumerated() {
            if token == .open { openStack.append(i) }
            if token == .close { openStack.removeLast() }
        }
        if let unmatched = openStack.last { return .missingClose(openIndex: unmatched) }

        var parser = Parser(tokens: tokens, tiles: tiles)
        do {
            return .value(try parser.expression().value)
        } catch let violation as RuleViolation {
            return .violation(violation)
        } catch {
            return .incomplete
        }
    }

    private struct Operand {
        let value: Int
        let range: Range<Int>
    }

    private struct Parser {
        let tokens: [Token]
        let tiles: [Int]
        var position = 0

        mutating func expression() throws -> Operand {
            var left = try term()
            while position < tokens.count, case .op(let op) = tokens[position], op.precedence == 1 {
                position += 1
                left = try combine(left, op, try term())
            }
            return left
        }

        mutating func term() throws -> Operand {
            var left = try primary()
            while position < tokens.count, case .op(let op) = tokens[position], op.precedence == 2 {
                position += 1
                left = try combine(left, op, try primary())
            }
            return left
        }

        mutating func primary() throws -> Operand {
            let start = position
            switch tokens[position] {
            case .tile(let i):
                position += 1
                return Operand(value: tiles[i], range: start..<position)
            case .open:
                position += 1
                let inner: Operand
                do {
                    inner = try expression()
                } catch let violation as RuleViolation where violation.range == (start + 1)..<matchingClose(of: start) {
                    // The whole group is the offending step: highlight its parentheses too.
                    throw violation.withRange(start..<(matchingClose(of: start) + 1))
                }
                position += 1 // the matching ")" — balance was checked up front
                return Operand(value: inner.value, range: start..<position)
            default:
                throw ParseError.unexpectedToken
            }
        }

        func matchingClose(of open: Int) -> Int {
            var depth = 0
            for i in open..<tokens.count {
                if tokens[i] == .open { depth += 1 }
                if tokens[i] == .close { depth -= 1; if depth == 0 { return i } }
            }
            return tokens.count
        }

        func combine(_ a: Operand, _ op: Op, _ b: Operand) throws -> Operand {
            let range = a.range.lowerBound..<b.range.upperBound
            let value: Int
            switch op {
            case .add: value = a.value + b.value
            case .multiply: value = a.value * b.value
            case .subtract:
                value = a.value - b.value
                if value <= 0 { throw RuleViolation.notPositive(a.value, b.value, range: range) }
            case .divide:
                if a.value % b.value != 0 { throw RuleViolation.notWhole(a.value, b.value, range: range) }
                value = a.value / b.value
            }
            return Operand(value: value, range: range)
        }
    }

    private enum ParseError: Error { case unexpectedToken }
}
