import Testing
@testable import SixTiles

@Test func choosingMixKeys() {
    for n in 0...4 { #expect(KeyMap.command(for: String(n), phase: .choosingMix) == .deal(large: n)) }
    #expect(KeyMap.command(for: "5", phase: .choosingMix) == nil)
}

@Test func playingKeys() {
    for n in 1...6 { #expect(KeyMap.command(for: String(n), phase: .playing) == .token(.tile(n - 1))) }
    let expected: [(String, Command)] = [
        ("7", .token(.open)), ("8", .token(.close)),
        ("+", .token(.op(.add))), ("-", .token(.op(.subtract))),
        ("*", .token(.op(.multiply))), ("x", .token(.op(.multiply))), ("X", .token(.op(.multiply))),
        ("/", .token(.op(.divide))),
        ("\u{7F}", .delete), ("\u{8}", .delete), (".", .delete),
        ("\u{F739}", .clear),
        ("\r", .check), ("\u{3}", .check), ("=", .check),
        ("\u{1B}", .giveUp), ("?", .possible), ("s", .showSolution), ("S", .showSolution),
    ]
    for (key, command) in expected { #expect(KeyMap.command(for: key, phase: .playing) == command, "\(key.debugDescription)") }
    #expect(KeyMap.command(for: "9", phase: .playing) == nil)
    #expect(KeyMap.command(for: "0", phase: .playing) == nil)
}

@Test func finishedKeys() {
    #expect(KeyMap.command(for: " ", phase: .finished) == .next)
    #expect(KeyMap.command(for: "\r", phase: .finished) == .next)
    #expect(KeyMap.command(for: "\u{3}", phase: .finished) == .next)
    for n in 0...4 { #expect(KeyMap.command(for: String(n), phase: .finished) == .deal(large: n)) }
    #expect(KeyMap.command(for: "s", phase: .finished) == .showSolution)
    #expect(KeyMap.command(for: "S", phase: .finished) == .showSolution)
    #expect(KeyMap.command(for: "+", phase: .finished) == nil)
}
