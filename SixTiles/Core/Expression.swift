import Foundation

enum Op: CaseIterable, Equatable {
    case add, subtract, multiply, divide

    var symbol: String {
        switch self {
        case .add: return "+"
        case .subtract: return "\u{2212}"
        case .multiply: return "\u{00D7}"
        case .divide: return "\u{00F7}"
        }
    }

    var precedence: Int {
        switch self {
        case .add, .subtract: return 1
        case .multiply, .divide: return 2
        }
    }
}

enum Token: Equatable {
    case tile(Int)   // index into the puzzle's tiles, 0..<6
    case op(Op)
    case open
    case close
}

/// Token-based expression entry with grammar enforcement and undo/redo.
struct ExpressionBuilder: Equatable {
    let tiles: [Int]
    private(set) var tokens: [Token] = []
    private var undoStack: [[Token]] = []
    private var redoStack: [[Token]] = []

    init(tiles: [Int]) { self.tiles = tiles }

    var usedTiles: Set<Int> {
        Set(tokens.compactMap { if case .tile(let i) = $0 { return i } else { return nil } })
    }

    var openParens: Int {
        tokens.reduce(0) { count, t in
            switch t {
            case .open: return count + 1
            case .close: return count - 1
            default: return count
            }
        }
    }

    /// True at the start, after an operator, or after `(`.
    var expectsOperand: Bool {
        switch tokens.last {
        case nil, .op?, .open?: return true
        case .tile?, .close?: return false
        }
    }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    func canAppend(_ token: Token) -> Bool {
        switch token {
        case .tile(let i): return expectsOperand && tiles.indices.contains(i) && !usedTiles.contains(i)
        case .open: return expectsOperand
        case .op: return !expectsOperand
        case .close: return !expectsOperand && openParens > 0
        }
    }

    @discardableResult mutating func append(_ token: Token) -> Bool {
        guard canAppend(token) else { return false }
        commit(tokens + [token])
        return true
    }

    @discardableResult mutating func deleteLast() -> Bool {
        guard !tokens.isEmpty else { return false }
        commit(Array(tokens.dropLast()))
        return true
    }

    @discardableResult mutating func clear() -> Bool {
        guard !tokens.isEmpty else { return false }
        commit([])
        return true
    }

    @discardableResult mutating func undo() -> Bool {
        guard let previous = undoStack.popLast() else { return false }
        redoStack.append(tokens)
        tokens = previous
        return true
    }

    @discardableResult mutating func redo() -> Bool {
        guard let next = redoStack.popLast() else { return false }
        undoStack.append(tokens)
        tokens = next
        return true
    }

    var text: String { Self.format(tokens.map(text(for:))) }

    func text(for token: Token) -> String {
        switch token {
        case .tile(let i): return String(tiles[i])
        case .op(let op): return op.symbol
        case .open: return "("
        case .close: return ")"
        }
    }

    /// Joins pieces with single spaces, except no space after "(" and none before ")".
    static func format(_ pieces: [String]) -> String {
        var out = ""
        for piece in pieces {
            if !out.isEmpty && !out.hasSuffix("(") && piece != ")" { out += " " }
            out += piece
        }
        return out
    }

    private mutating func commit(_ newTokens: [Token]) {
        undoStack.append(tokens)
        redoStack.removeAll()
        tokens = newTokens
    }
}
