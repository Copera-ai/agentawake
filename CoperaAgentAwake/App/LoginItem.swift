import Foundation
import ServiceManagement

/// "Open at login". On by default, because it is what restores the choice after a restart.
@MainActor
enum LoginItem {
    private static let handledKey = "didEnableLoginItem"

    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    /// Only from an Applications folder: registering a copy inside the disk image would
    /// leave a login item pointing nowhere.
    static func enableOnFirstLaunch() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: handledKey), Bundle.main.bundlePath.contains("/Applications/") else { return }
        defaults.set(true, forKey: handledKey)
        setEnabled(true)
    }

    static func forgetFirstLaunch() {
        UserDefaults.standard.removeObject(forKey: handledKey)
    }

    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else if SMAppService.mainApp.status != .notRegistered {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            Log.app.error("login item: \(error.localizedDescription, privacy: .public)")
        }
        // Turned off by the user in System Settings: only they can allow it again.
        if enabled, SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}
