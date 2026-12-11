import SwiftUI

struct SettingsView: View {
    @AppStorage(SettingsKey.timeLimit) private var timeLimit = 30
    @AppStorage(SettingsKey.tickSound) private var tickSound = false
    @AppStorage(SettingsKey.showRunningValue) private var showRunningValue = false
    @AppStorage(SettingsKey.onlySolvable) private var onlySolvable = false

    var body: some View {
        Form {
            Picker("Time limit", selection: $timeLimit) {
                Text("30 s").tag(30)
                Text("45 s").tag(45)
                Text("60 s").tag(60)
                Text("Off").tag(0)
            }
            Toggle("Tick in the last 5 seconds", isOn: $tickSound)
            Toggle("Show running value while typing", isOn: $showRunningValue)
            Toggle("Only deal solvable targets", isOn: $onlySolvable)
        }
        .formStyle(.grouped)
        .frame(width: 400)
        .fixedSize()
    }
}
