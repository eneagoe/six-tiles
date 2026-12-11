import SwiftUI

struct ControlsView: View {
    let session: GameSession
    let act: (Command) -> Void

    var body: some View {
        VStack(spacing: 10) {
            if session.phase == .finished {
                HStack(spacing: 10) {
                    KeyButton(label: "Next puzzle", hint: "space", prominent: true) { act(.next) }
                    KeyButton(label: "Show solution", hint: "S") { act(.showSolution) }
                }
                HStack(spacing: 10) {
                    Text("New mix, large tiles:").font(.system(size: 18)).foregroundStyle(.secondary)
                    ForEach(0...4, id: \.self) { n in
                        KeyButton(label: "\(n)", hint: "key \(n)") { act(.deal(large: n)) }
                    }
                }
            } else {
                HStack(spacing: 10) {
                    KeyButton(label: "(", hint: "7") { act(.token(.open)) }
                    KeyButton(label: ")", hint: "8") { act(.token(.close)) }
                    KeyButton(label: Op.add.symbol, hint: "+") { act(.token(.op(.add))) }
                    KeyButton(label: Op.subtract.symbol, hint: "-") { act(.token(.op(.subtract))) }
                    KeyButton(label: Op.multiply.symbol, hint: "*") { act(.token(.op(.multiply))) }
                    KeyButton(label: Op.divide.symbol, hint: "/") { act(.token(.op(.divide))) }
                    KeyButton(label: "Possible?", hint: "?") { act(.possible) }
                    KeyButton(label: "Solution", hint: "S") { act(.showSolution) }
                }
                HStack(spacing: 10) {
                    KeyButton(label: "⌫", hint: "delete") { act(.delete) }
                    KeyButton(label: "↶", hint: "⌘Z") { act(.undo) }
                    KeyButton(label: "↷", hint: "⇧⌘Z") { act(.redo) }
                    KeyButton(label: "Give up", hint: "esc") { act(.giveUp) }
                    KeyButton(label: "Check", hint: "enter", prominent: true) { act(.check) }
                }
            }
        }
        .frame(height: 98)
        .disabled(session.phase == .choosingMix)
        .opacity(session.phase == .choosingMix ? 0.4 : 1)
    }
}

struct KeyButton: View {
    let label: String
    let hint: String
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(label).font(.system(size: 18, weight: .semibold, design: .monospaced))
                Text(hint).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .frame(minWidth: 52, minHeight: 44)
            .padding(.horizontal, 6)
            .background(RoundedRectangle(cornerRadius: 8)
                .fill(prominent ? Color.accentColor.opacity(0.35) : Color.secondary.opacity(0.15)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
    }
}
