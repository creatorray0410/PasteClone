import Foundation
import Combine

class SettingsManager: ObservableObject {
    static let shared = SettingsManager()

    @Published var excludedBundleIDs: Set<String> {
        didSet { save() }
    }

    @Published var maxHistoryDays: Int {
        didSet { save() }
    }

    @Published var showInDock: Bool {
        didSet { save() }
    }

    @Published var playSoundOnCopy: Bool {
        didSet { save() }
    }

    @Published var launchAtLogin: Bool {
        didSet { save() }
    }

    private let defaults = UserDefaults.standard

    private init() {
        let defs = defaults
        self.excludedBundleIDs = Set(defs.stringArray(forKey: "excludedBundleIDs") ?? [
            "com.agilebits.onepassword7",
            "com.lastpass.LastPass",
            "com.bitwarden.desktop"
        ])
        let days = defs.integer(forKey: "maxHistoryDays")
        self.maxHistoryDays = days == 0 ? 30 : days
        self.showInDock = defs.bool(forKey: "showInDock")
        self.playSoundOnCopy = defs.bool(forKey: "playSoundOnCopy")
        self.launchAtLogin = defs.bool(forKey: "launchAtLogin")
    }

    func addExcludedApp(_ bundleID: String) {
        excludedBundleIDs.insert(bundleID)
    }

    func removeExcludedApp(_ bundleID: String) {
        excludedBundleIDs.remove(bundleID)
    }

    private func save() {
        defaults.set(Array(excludedBundleIDs), forKey: "excludedBundleIDs")
        defaults.set(maxHistoryDays, forKey: "maxHistoryDays")
        defaults.set(showInDock, forKey: "showInDock")
        defaults.set(playSoundOnCopy, forKey: "playSoundOnCopy")
        defaults.set(launchAtLogin, forKey: "launchAtLogin")
    }
}
