import Testing
@testable import SixTiles

private func makeBuilder() -> ExpressionBuilder { ExpressionBuilder(tiles: [100, 4, 7, 3, 9, 1]) }

@Test func operandExpectedAtStart() {
    let b = makeBuilder()
    #expect(!b.canAppend(.op(.add)))
    #expect(!b.canAppend(.close))
    #expect(b.canAppend(.tile(0)))
    #expect(b.canAppend(.open))
}

@Test func tileThenTileRejected() {
    var b = makeBuilder()
    do { let ok = b.append(.tile(0)); #expect(ok) }
    do { let ok = b.append(.tile(1)); #expect(!ok) }
    #expect(b.tokens == [.tile(0)])
}

@Test func usedTileRejected() {
    var b = makeBuilder()
    b.append(.tile(0)); b.append(.op(.add))
    do { let ok = b.append(.tile(0)); #expect(!ok) }
}

@Test func closeNeedsOpen() {
    var b = makeBuilder()
    b.append(.tile(0))
    do { let ok = b.append(.close); #expect(!ok) }
    var c = makeBuilder()
    c.append(.open); c.append(.tile(0))
    do { let ok = c.append(.close); #expect(ok) }
    #expect(c.openParens == 0)
}

@Test func textFormat() {
    var b = makeBuilder()
    for t: Token in [.open, .tile(0), .op(.add), .tile(1), .close, .op(.multiply), .tile(2), .op(.subtract), .tile(3)] {
        do { let ok = b.append(t); #expect(ok) }
    }
    #expect(b.text == "(100 + 4) × 7 − 3")
}

@Test func undoRestoresTile() {
    var b = makeBuilder()
    b.append(.tile(0))
    do { let ok = b.undo(); #expect(ok) }
    #expect(b.tokens.isEmpty)
    #expect(b.usedTiles.isEmpty)
    #expect(b.canAppend(.tile(0)))
}

@Test func newEditClearsRedo() {
    var b = makeBuilder()
    b.append(.tile(0)); b.undo(); b.append(.tile(1))
    #expect(!b.canRedo)
}

@Test func undoClear() {
    var b = makeBuilder()
    b.append(.tile(0)); b.append(.op(.add)); b.append(.tile(1))
    let before = b.tokens
    do { let ok = b.clear(); #expect(ok) }
    #expect(b.tokens.isEmpty)
    do { let ok = b.undo(); #expect(ok) }
    #expect(b.tokens == before)
}

@Test func redoReapplies() {
    var b = makeBuilder()
    b.append(.tile(0)); b.undo()
    do { let ok = b.redo(); #expect(ok) }
    #expect(b.tokens == [.tile(0)])
}

@Test func failedAppendIsNotUndoable() {
    var b = makeBuilder()
    do { let ok = b.append(.close); #expect(!ok) }
    #expect(!b.canUndo)
}
