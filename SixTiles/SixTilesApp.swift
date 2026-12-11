import AppKit
import SwiftData
import SwiftUI

@main
struct SixTilesApp: App {
    private let container: ModelContainer
    @State private var session: GameSession

    init() {
        SettingsKey.registerDefaults()
        let testing = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        do {
            container = try Store.makeContainer(inMemory: testing)
        } catch {
            fatalError("Six Tiles could not open its database: \(error)")
        }
        let session = GameSession(
            sink: SwiftDataAttemptSink(context: container.mainContext),
            timeLimit: { UserDefaults.standard.integer(forKey: SettingsKey.timeLimit) },
            onlySolvable: { UserDefaults.standard.bool(forKey: SettingsKey.onlySolvable) })
        _session = State(initialValue: session)
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { session.abandonIfPlaying() }
        }
    }

    var body: some Scene {
        Window("Six Tiles", id: "main") {
            ContentView(session: session)
        }
        .windowResizability(.contentSize)
        .modelContainer(container)
        .commands { GameCommands(session: session) }

        Window("Statistics", id: "stats") {
            StatsView()
        }
        .windowResizability(.contentSize)
        .modelContainer(container)

        Settings {
            SettingsView()
        }
    }
}

struct GameCommands: Commands {
    let session: GameSession
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Puzzle") { session.perform(.newPuzzle) }
                .keyboardShortcut("n")
        }
        CommandGroup(replacing: .undoRedo) {
            Button("Undo") { session.perform(.undo) }
                .keyboardShortcut("z")
            Button("Redo") { session.perform(.redo) }
                .keyboardShortcut("z", modifiers: [.command, .shift])
        }
        CommandGroup(before: .windowList) {
            Button("Statistics") { openWindow(id: "stats") }
                .keyboardShortcut("s", modifiers: [.command, .shift])
            Divider()
        }
    }
}
