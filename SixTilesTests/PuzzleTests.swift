import Testing
@testable import SixTiles

@Test func targetsStayInRange() {
    var rng = AnyRandom(SeededGenerator(seed: 1))
    let targets = (0..<10_000).map { _ in Dealer.drawTarget(using: &rng) }
    #expect(targets.allSatisfy { (101...999).contains($0) })
    #expect(targets.min()! <= 110)
    #expect(targets.max()! >= 990)
}

@Test(arguments: 0...4) func dealUsesPools(large: Int) {
    var rng = AnyRandom(SeededGenerator(seed: UInt64(large) + 10))
    for _ in 0..<1_000 {
        let tiles = Dealer.dealTiles(large: large, using: &rng)
        #expect(tiles.count == 6)
        let bigs = Array(tiles.prefix(large)), smalls = Array(tiles.dropFirst(large))
        #expect(bigs.allSatisfy { Dealer.largePool.contains($0) })
        #expect(Set(bigs).count == bigs.count)
        #expect(smalls.allSatisfy { (1...10).contains($0) })
        for v in Set(smalls) { #expect(smalls.filter { $0 == v }.count <= 2) }
    }
}

@Test func scoring() {
    #expect(Scoring.points(value: 725, target: 725) == 10)
    #expect(Scoring.points(value: 720, target: 725) == 7)
    #expect(Scoring.points(value: 731, target: 725) == 5)
    #expect(Scoring.points(value: 735, target: 725) == 5)
    #expect(Scoring.points(value: 736, target: 725) == 0)
}
