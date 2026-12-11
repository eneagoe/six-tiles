import Foundation

enum SettingsKey {
    static let timeLimit = "timeLimit"
    static let tickSound = "tickSound"
    static let showRunningValue = "showRunningValue"
    static let onlySolvable = "onlySolvable"

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            timeLimit: 30, tickSound: false, showRunningValue: false, onlySolvable: false,
        ])
    }
}
