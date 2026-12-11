import SwiftData
import SwiftUI

struct StatsView: View {
    @Query(sort: \Attempt.date) private var attempts: [Attempt]

    var body: some View {
        let records = attempts.map(\.record)
        let byLarge = Stats.byLargeCount(records)
        Form {
            Section("Overall") { summaryRows(Stats.summary(records), streaks: true) }
            Section("By large tiles") {
                Grid(alignment: .trailing, horizontalSpacing: 24, verticalSpacing: 6) {
                    GridRow {
                        Text("Large").gridColumnAlignment(.leading)
                        Text("Played"); Text("Exact"); Text("Avg time")
                    }
                    .foregroundStyle(.secondary)
                    ForEach(0...4, id: \.self) { n in
                        let s = byLarge[n]!
                        GridRow {
                            Text("\(n)").gridColumnAlignment(.leading)
                            Text("\(s.played)"); Text(percent(s.exactPercent)); Text(seconds(s.averageExactSeconds))
                        }
                    }
                }
                .monospacedDigit()
            }
            Section("Last 7 days") {
                summaryRows(Stats.summary(Stats.since(days: 7, records, now: .now, calendar: .current)), streaks: false)
            }
            Section("Last 30 days") {
                summaryRows(Stats.summary(Stats.since(days: 30, records, now: .now, calendar: .current)), streaks: false)
            }
        }
        .formStyle(.grouped)
        .font(.system(size: 15))
        .frame(width: 420)
        .fixedSize()
    }

    @ViewBuilder
    private func summaryRows(_ s: StatsSummary, streaks: Bool) -> some View {
        LabeledContent("Played", value: "\(s.played)")
        LabeledContent("Exact", value: "\(s.exact) (\(percent(s.exactPercent)))")
        LabeledContent("Exact in time", value: "\(s.exactInTime) (\(percent(s.inTimePercent)))")
        LabeledContent("Average time to exact", value: seconds(s.averageExactSeconds))
        if streaks {
            LabeledContent("Current streak", value: "\(s.currentStreak)")
            LabeledContent("Best streak", value: "\(s.bestStreak)")
        }
    }

    private func percent(_ value: Int?) -> String { value.map { "\($0)%" } ?? "–" }
    private func seconds(_ value: Int?) -> String { value.map { "\($0)s" } ?? "–" }
}
