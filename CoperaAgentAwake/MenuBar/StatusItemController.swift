import AppKit
import AwakeKit
import Observation
import SwiftUI

/// The menu bar icon and its menu: the entire interface of the app.
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    var uninstall: @MainActor () -> Void = {}

    private let controller: AwakeController
    private let updater: Updater
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()
    private let row = NSHostingView(rootView: SwitchRow())
    private let loginItem = NSMenuItem()
    private let updateItem = NSMenuItem()
    private var timer: Timer?

    init(controller: AwakeController, updater: Updater) {
        self.controller = controller
        self.updater = updater
        super.init()
        buildMenu()
        statusItem.menu = menu
        controller.willAskForPassword = { [weak self] in await self?.closeMenu() }
        render()
        // Another tool (or a macOS update) can change the setting: keep the icon honest.
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.controller.refresh() }
        }
        timer.tolerance = 10
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func openMenu() {
        statusItem.button?.performClick(nil)
    }

    // MARK: - Menu

    private func closeMenu() async {
        menu.cancelTrackingWithoutAnimation()
        // `menuDidClose` is too early: the menu is still on screen and tracking events. The
        // default run loop mode only comes back once it is really gone.
        await withCheckedContinuation { continuation in
            RunLoop.main.perform(inModes: [.default]) { continuation.resume() }
        }
        try? await Task.sleep(for: .milliseconds(100))
    }

    func menuWillOpen(_ menu: NSMenu) {
        loginItem.state = LoginItem.isEnabled ? .on : .off
        #if DEBUG
        if DebugHooks.isActive { loginItem.state = .on }
        #endif
        updateItem.isHidden = !updater.isAvailable
        updateItem.title = updater.availableUpdateVersion.map { String(localized: "Update to version \($0)…") }
            ?? String(localized: "Check for Updates…")
        controller.refresh()
        updateRow()
    }

    private func buildMenu() {
        menu.delegate = self
        menu.autoenablesItems = false
        let rowItem = NSMenuItem()
        rowItem.view = row
        menu.addItem(rowItem)
        menu.addItem(.separator())
        configure(loginItem, String(localized: "Open at Login"), #selector(toggleLoginItem))
        configure(updateItem, String(localized: "Check for Updates…"), #selector(checkForUpdates))
        configure(NSMenuItem(), String(localized: "Uninstall…"), #selector(uninstallApp))
        menu.addItem(.separator())
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let about = NSMenuItem(title: "Copera AgentAwake \(version)", action: nil, keyEquivalent: "")
        about.isEnabled = false
        menu.addItem(about)
        configure(NSMenuItem(), String(localized: "Quit"), #selector(quit), key: "q")
    }

    private func configure(_ item: NSMenuItem, _ title: String, _ action: Selector, key: String = "") {
        item.title = title
        item.action = action
        item.keyEquivalent = key
        item.target = self
        menu.addItem(item)
    }

    // MARK: - State

    /// Redraws now and again whenever the controller changes.
    private func render() {
        withObservationTracking {
            let awake = controller.isAwake == true
            updateRow()
            let label = awake ? String(localized: "Copera AgentAwake: keeping your Mac awake")
                : String(localized: "Copera AgentAwake: your Mac sleeps normally")
            let icon = EyeIcon.image(awake: awake)
            icon.accessibilityDescription = label
            statusItem.button?.image = icon
            statusItem.button?.toolTip = label
        } onChange: { [weak self] in
            Task { @MainActor in self?.render() }
        }
    }

    private func updateRow() {
        row.rootView = SwitchRow(
            isOn: controller.isAwake == true,
            isEnabled: !controller.isChanging,
            detail: detail,
            allDetails: Detail.all,
            isIndented: loginItem.state == .on
        ) { [controller] awake in
            Task { await controller.setAwake(awake) }
        }
        row.setFrameSize(row.fittingSize)
    }

    private enum Detail {
        static let awake = String(localized: "Does not sleep, even with the lid closed")
        static let normal = String(localized: "Your Mac sleeps normally")
        static let unknown = String(localized: "macOS does not report the sleep setting")
        static let needsPermission = String(localized: "Turn it on or off again to allow it")
        static let notApplied = String(localized: "macOS did not apply the change")
        static let failed = String(localized: "Could not get permission")
        static let all = [awake, normal, unknown, needsPermission, notApplied, failed]
    }

    private var detail: String {
        switch controller.problem {
        case .needsPermission: return Detail.needsPermission
        case .notApplied: return Detail.notApplied
        case .failed: return Detail.failed
        case nil: break
        }
        switch controller.isAwake {
        case true: return Detail.awake
        case false: return Detail.normal
        default: return Detail.unknown
        }
    }

    // MARK: - Actions

    @objc private func toggleLoginItem() { LoginItem.setEnabled(!LoginItem.isEnabled) }
    @objc private func checkForUpdates() { updater.checkForUpdates() }
    @objc private func uninstallApp() { uninstall() }
    @objc private func quit() { NSApp.terminate(nil) }
}
