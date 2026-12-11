import Foundation
import SwiftData

@Model
final class Attempt {
    var date: Date
    var target: Int
    var tiles: [Int]
    var largeCount: Int
    var expression: String
    var outcomeRaw: String
    var tries: Int
    var seconds: Double
    var overtime: Bool
    var timeLimit: Int?
    var bestOffBy: Int?
    var solvable: Bool?

    init(_ record: AttemptRecord) {
        date = record.date
        target = record.target
        tiles = record.tiles
        largeCount = record.largeCount
        expression = record.expression
        outcomeRaw = record.outcome.rawValue
        tries = record.tries
        seconds = record.seconds
        overtime = record.overtime
        timeLimit = record.timeLimit
        bestOffBy = record.bestOffBy
        solvable = record.solvable
    }

    var record: AttemptRecord {
        AttemptRecord(date: date, target: target, tiles: tiles, largeCount: largeCount, expression: expression,
                      outcome: Outcome(rawValue: outcomeRaw) ?? .abandoned, tries: tries, seconds: seconds,
                      overtime: overtime, timeLimit: timeLimit, bestOffBy: bestOffBy, solvable: solvable)
    }
}

enum Store {
    /// Explicit location: the default `default.store` name is shared by all non-sandboxed apps.
    static var url: URL {
        URL.applicationSupportDirectory.appending(path: "SixTiles/SixTiles.store")
    }

    static func makeContainer(inMemory: Bool) throws -> ModelContainer {
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        } else {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            configuration = ModelConfiguration(url: url)
        }
        return try ModelContainer(for: Attempt.self, configurations: configuration)
    }
}

final class SwiftDataAttemptSink: AttemptSink {
    private let context: ModelContext

    init(context: ModelContext) { self.context = context }

    func record(_ attempt: AttemptRecord) {
        context.insert(Attempt(attempt))
        do {
            try context.save()
        } catch {
            NSLog("Six Tiles: failed to save attempt: \(error)")
        }
    }
}
