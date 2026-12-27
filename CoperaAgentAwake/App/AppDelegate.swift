import AppKit
import AwakeKit
import os

enum Log {
    static let app = Logger(subsystem: "ai.copera.agentawake", category: "app")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var controller: AwakeController?
    private var statusItem: StatusItemController?
    private let updater = Updater()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = AwakeController(backend: makeBackend())
        self.controller = controller
        let statusItem = StatusItemController(controller: controller, updater: updater)
        statusItem.uninstall = { [weak self] in self?.confirmUninstall() }
        self.statusItem = statusItem
        LoginItem.enableOnFirstLaunch()
        Task {
            await controller.restoreChoice()
            #if DEBUG
            DebugHooks.run(statusItem: statusItem)
            #endif
        }
    }

    /// Opening the app again (Finder, Spotlight) shows its menu: there is no window.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        statusItem?.openMenu()
        return false
    }

    private func makeBackend() -> any SleepBackend {
        #if DEBUG
        if let fake = DebugHooks.fakeBackend() { return fake }
        #endif
        return SystemSleepBackend(prompts: .init(
            install: String(localized: "Copera AgentAwake needs your password once, so it can turn sleep on and off."),
            uninstall: String(localized: "Copera AgentAwake needs your password to restore normal sleep and remove its permission.")
        ))
    }

    private func confirmUninstall() {
        guard let controller else { return }
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = String(localized: "Uninstall Copera AgentAwake?")
        alert.informativeText = String(localized: "Your Mac goes back to sleeping normally, the permission is removed and the app moves to the Trash.")
        alert.addButton(withTitle: String(localized: "Uninstall")).hasDestructiveAction = true
        alert.addButton(withTitle: String(localized: "Cancel"))
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        do {
            try controller.uninstall()
        } catch {
            if case .failed(let message) = error { showFailure(message) }
            return
        }
        LoginItem.setEnabled(false)
        LoginItem.forgetFirstLaunch()
        NSWorkspace.shared.recycle([Bundle.main.bundleURL]) { _, _ in
            Task { @MainActor in NSApp.terminate(nil) }
        }
    }

    private func showFailure(_ message: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = String(localized: "Could not uninstall")
        alert.informativeText = message
        alert.runModal()
    }
}
