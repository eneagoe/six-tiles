import SwiftUI

struct SessionBarView: View {
    let records: [AttemptRecord]

    var body: some View {
        Text(Stats.sessionLine(Stats.summary(Stats.today(records, now: .now, calendar: .current))))
            .font(.system(size: 15))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
    }
}
