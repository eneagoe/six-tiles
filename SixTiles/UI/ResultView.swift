import SwiftUI

struct ResultView: View {
    let session: GameSession

    var body: some View {
        VStack(spacing: 4) {
            Text(message ?? " ")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(color)
            Text(session.phase == .finished ? "Space: next · 0–4: new mix · S: show solution" : " ")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
        }
        .frame(minHeight: 50)
    }

    private var message: String? {
        switch session.feedback {
        case nil: return nil
        case .incomplete: return "Incomplete"
        case .missingClose: return "Missing )"
        case .violation(let violation): return violation.message
        case let .offBy(value, by, points): return "\(value) — off by \(by) · \(points) pts"
        case let .exact(value, seconds, overtime):
            return "✓ Exact! \(value) · \(Int(seconds.rounded()))s" + (overtime ? " · overtime" : "")
        case .gaveUp: return "Gave up"
        case .possible(let result):
            return result.solution != nil ? "Yes, it's possible"
                : "No — closest is \(result.closest) (off by \(abs(result.closest - session.target)))"
        case .solution(let result):
            return result.solution.map { "Solution: \($0)" }
                ?? "No exact solution — closest is \(result.closest)"
        }
    }

    private var color: Color {
        switch session.feedback {
        case .exact?: return .green
        case .offBy?: return .orange
        case .violation?, .missingClose?, .incomplete?: return .red
        case .possible?, .solution?: return .blue
        default: return .secondary
        }
    }
}
