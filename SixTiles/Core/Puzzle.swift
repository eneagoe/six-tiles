import Foundation

struct Puzzle: Equatable {
    let target: Int
    let tiles: [Int]
    let largeCount: Int
}

/// Deterministic generator (SplitMix64) for tests and reproducible deals.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Type-erased generator so the session can hold either a seeded or system generator.
struct AnyRandom: RandomNumberGenerator {
    private var base: any RandomNumberGenerator
    init(_ base: any RandomNumberGenerator) { self.base = base }
    mutating func next() -> UInt64 { base.next() }
}

enum Dealer {
    static let largePool = [25, 50, 75, 100]
    static let smallPool = (1...10).flatMap { [$0, $0] }

    static func drawTarget(using rng: inout AnyRandom) -> Int {
        Int.random(in: 101...999, using: &rng)
    }

    /// Large tiles first, then small tiles; both drawn without replacement.
    static func dealTiles(large: Int, using rng: inout AnyRandom) -> [Int] {
        precondition((0...4).contains(large), "large count must be 0...4")
        let bigs = largePool.shuffled(using: &rng).prefix(large)
        let smalls = smallPool.shuffled(using: &rng).prefix(6 - large)
        return Array(bigs) + Array(smalls)
    }
}

enum Scoring {
    static func points(value: Int, target: Int) -> Int {
        switch abs(value - target) {
        case 0: return 10
        case 1...5: return 7
        case 6...10: return 5
        default: return 0
        }
    }
}
