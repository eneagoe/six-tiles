import Foundation
import SwiftData
import Testing
@testable import SixTiles

@MainActor @Test func sinkRoundTrips() throws {
    let container = try Store.makeContainer(inMemory: true)
    let sink = SwiftDataAttemptSink(context: container.mainContext)
    let record = AttemptRecord(date: Date(timeIntervalSince1970: 1000), target: 725, tiles: [100, 4, 7, 3, 9, 1],
                               largeCount: 1, expression: "(100 + 4) × 7 − 3", outcome: .exact, tries: 2,
                               seconds: 22.5, overtime: false, timeLimit: 30, bestOffBy: 0, solvable: nil)
    sink.record(record)
    let fetched = try container.mainContext.fetch(FetchDescriptor<Attempt>())
    #expect(fetched.map(\.record) == [record])
}

@Test func storeURL() {
    #expect(Store.url.path.hasSuffix("Application Support/SixTiles/SixTiles.store"))
}

@MainActor @Test func solvableRoundTrips() throws {
    let container = try Store.makeContainer(inMemory: true)
    let sink = SwiftDataAttemptSink(context: container.mainContext)
    let record = AttemptRecord(date: Date(timeIntervalSince1970: 2000), target: 999, tiles: [1, 1, 2, 2, 3, 3],
                               largeCount: 0, expression: "", outcome: .gaveUp, tries: 0, seconds: 5,
                               overtime: false, timeLimit: nil, bestOffBy: nil, solvable: false)
    sink.record(record)
    let fetched = try container.mainContext.fetch(FetchDescriptor<Attempt>())
    #expect(fetched.map(\.record) == [record])
}
