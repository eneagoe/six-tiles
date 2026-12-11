import AppKit
import SwiftData
import SwiftUI

struct ContentView: View {
    let session: GameSession
    @Query(sort: \Attempt.date) private var attempts: [Attempt]
    @AppStorage(SettingsKey.showRunningValue) private var showRunningValue = false
    @AppStorage(SettingsKey.tickSound) private var tickSound = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 22) {
                header
                TileRowView(session: session, act: act)
                ExpressionView(session: session, showRunningValue: showRunningValue)
                ControlsView(session: session, act: act)
                ResultView(session: session)
            }
            .padding(28)
            Divider()
            SessionBarView(records: attempts.map(\.record))
        }
        .frame(width: 760)
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onAppear { focused = true }
        .onKeyPress(phases: .down) { press in
            guard !press.modifiers.contains(.command),
                  let command = KeyMap.command(for: press.characters, phase: session.phase)
            else { return .ignored }
            session.perform(command)
            return .handled
        }
        .task(id: session.startedAt) { await tickLoop() }
    }

    private var header: some View {
        ZStack {
            Text(String(session.target))
                .font(.system(size: 64, weight: .bold, design: .monospaced))
                .padding(.horizontal, 28)
                .padding(.vertical, 6)
                .background(RoundedRectangle(cornerRadius: 14).fill(.quaternary))
            HStack {
                Spacer()
                TimerView(session: session)
            }
        }
    }

    private func act(_ command: Command) {
        session.perform(command)
        focused = true
    }

    private func tickLoop() async {
        var lastSecond: Int?
        while !Task.isCancelled {
            if tickSound, session.phase == .playing, let remaining = session.remaining(at: .now) {
                let second = Int(remaining.rounded(.up))
                if second != lastSecond, (1...5).contains(second) { NSSound(named: "Tink")?.play() }
                lastSecond = second
            }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }
}

struct TimerView: View {
    let session: GameSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.2)) { context in
            if session.startedAt != nil, let remaining = session.remaining(at: context.date) {
                let overtime = remaining < 0
                let seconds = overtime ? Int((-remaining).rounded(.down)) : Int(remaining.rounded(.up))
                Label((overtime ? "+" : "") + String(format: "%d:%02d", seconds / 60, seconds % 60),
                      systemImage: "timer")
                    .font(.system(size: 22, weight: .medium, design: .monospaced))
                    .foregroundStyle(overtime ? Color.red : (remaining <= 5 ? Color.orange : Color.secondary))
            }
        }
    }
}
