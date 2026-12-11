import Foundation

enum Phase: Equatable {
    case choosingMix, playing, finished
}

enum Command: Equatable {
    case token(Token)
    case delete, clear, undo, redo, check, giveUp
    case deal(large: Int)
    case next, newPuzzle, possible, showSolution
}

/// Maps the characters of a key press to a command for the current phase.
enum KeyMap {
    static func command(for characters: String, phase: Phase) -> Command? {
        switch phase {
        case .choosingMix:
            return largeCount(characters).map { .deal(large: $0) }
        case .finished:
            switch characters {
            case " ", "\r", "\u{3}": return .next
            case "s", "S": return .showSolution
            default: return largeCount(characters).map { .deal(large: $0) }
            }
        case .playing:
            switch characters {
            case "1", "2", "3", "4", "5", "6": return .token(.tile(Int(characters)! - 1))
            case "7": return .token(.open)
            case "8": return .token(.close)
            case "+": return .token(.op(.add))
            case "-": return .token(.op(.subtract))
            case "*", "x", "X": return .token(.op(.multiply))
            case "/": return .token(.op(.divide))
            case "\u{7F}", "\u{8}", ".": return .delete
            case "\u{F739}": return .clear
            case "\r", "\u{3}", "=": return .check
            case "\u{1B}": return .giveUp
            case "?": return .possible
            case "s", "S": return .showSolution
            default: return nil
            }
        }
    }

    private static func largeCount(_ characters: String) -> Int? {
        guard let n = Int(characters), (0...4).contains(n), characters.count == 1 else { return nil }
        return n
    }
}
