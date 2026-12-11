import SwiftUI

struct ExpressionView: View {
    let session: GameSession
    let showRunningValue: Bool

    var body: some View {
        VStack(spacing: 6) {
            expressionText
                .font(.system(size: 30, weight: .medium, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding(.horizontal, 12)
                .background(RoundedRectangle(cornerRadius: 10).fill(.background.secondary))
                .modifier(ShakeEffect(animatableData: CGFloat(session.rejectCount)))
                .animation(.linear(duration: 0.3), value: session.rejectCount)
            Text(runningValue ?? " ")
                .font(.system(size: 18, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }

    private var expressionText: Text {
        let builder = session.builder
        guard session.phase != .choosingMix else {
            return Text("Choose 0–4 large tiles").foregroundColor(.secondary)
        }
        guard !builder.tokens.isEmpty else {
            return Text(session.phase == .playing ? "1–6 tiles · 7 8 parentheses · + − × ÷" : " ")
                .foregroundColor(.secondary)
        }
        let highlight = highlightRange
        var text = Text("")
        var previous: Token?
        for (i, token) in builder.tokens.enumerated() {
            if previous != nil && previous != .open && token != .close { text = text + Text(" ") }
            var piece = Text(builder.text(for: token))
            if highlight?.contains(i) == true { piece = piece.foregroundColor(.red) }
            text = text + piece
            previous = token
        }
        if session.phase == .playing { text = text + Text("▌").foregroundColor(.secondary) }
        return text
    }

    private var highlightRange: Range<Int>? {
        switch session.feedback {
        case .violation(let violation)?: return violation.range
        case .missingClose(let index)?: return index..<(index + 1)
        default: return nil
        }
    }

    private var runningValue: String? {
        guard showRunningValue, session.phase == .playing,
              case .value(let value) = Evaluator.evaluate(session.builder.tokens, tiles: session.builder.tiles)
        else { return nil }
        return "= \(value)"
    }
}
