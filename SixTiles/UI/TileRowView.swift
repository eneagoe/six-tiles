import SwiftUI

struct TileRowView: View {
    let session: GameSession
    let act: (Command) -> Void

    var body: some View {
        Group {
            if session.phase == .choosingMix {
                HStack(spacing: 14) {
                    Text("Large tiles?")
                        .font(.system(size: 22, weight: .medium))
                    ForEach(0...4, id: \.self) { n in
                        TileButton(value: String(n), hint: nil, dimmed: false) { act(.deal(large: n)) }
                    }
                }
            } else if let puzzle = session.puzzle {
                HStack(spacing: 14) {
                    ForEach(puzzle.tiles.indices, id: \.self) { i in
                        TileButton(value: String(puzzle.tiles[i]), hint: String(i + 1),
                                   dimmed: session.builder.usedTiles.contains(i)) { act(.token(.tile(i))) }
                    }
                }
            }
        }
        .frame(height: 96)
    }
}

struct TileButton: View {
    let value: String
    let hint: String?
    let dimmed: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(value)
                    .font(.system(size: 34, weight: .bold, design: .monospaced))
                    .frame(width: 80, height: 62)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.accentColor.opacity(0.18)))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.accentColor.opacity(0.5)))
                if let hint {
                    Text(hint)
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
            .opacity(dimmed ? 0.3 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
    }
}
