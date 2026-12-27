#if DEBUG
import AppKit
import AwakeKit

/// Launch arguments for screenshots (Debug builds only). They never touch the real setting:
///
///     open "Copera AgentAwake Dev.app" --args -UITestState on|off -UITestOpenMenu YES
@MainActor
enum DebugHooks {
    static var isActive: Bool { UserDefaults.standard.string(forKey: "UITestState") != nil }

    static func fakeBackend() -> (any SleepBackend)? {
        guard let state = UserDefaults.standard.string(forKey: "UITestState") else { return nil }
        // Start clean, or the choice from the previous run would be restored.
        UserDefaults.standard.removeObject(forKey: "keepAwake")
        return FakeBackend(disabled: state == "on")
    }

    static func run(statusItem: StatusItemController) {
        guard UserDefaults.standard.bool(forKey: "UITestOpenMenu") else { return }
        // A timer, not a Task: an open menu would block the main queue the Task runs on,
        // which a real click does not do.
        let timer = Timer(timeInterval: 1, repeats: false) { _ in
            MainActor.assumeIsolated { statusItem.openMenu() }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    private final class FakeBackend: SleepBackend {
        private var disabled: Bool
        let hasPermission = true

        init(disabled: Bool) { self.disabled = disabled }

        func isSleepDisabled() -> Bool? { disabled }
        func setSleepDisabled(_ disabled: Bool) async -> Bool {
            self.disabled = disabled
            return true
        }
        func installPermission() throws(AuthorizationError) {}
        func removePermission() throws(AuthorizationError) {}
    }
}
#endif
