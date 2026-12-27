import Foundation
import Observation

/// The whole app in one object: the live state, the user's last choice, and how to
/// move from one to the other.
@MainActor
@Observable
public final class AwakeController {
    public enum Problem: Equatable, Sendable {
        /// The choice could not be applied without a password (the sudo rule is missing).
        case needsPermission
        /// The command ran but macOS did not change the setting.
        case notApplied
        case failed(String)
    }

    static let choiceKey = "keepAwake"

    /// What macOS reports right now, never what the app hopes for.
    public private(set) var isAwake: Bool?
    public private(set) var problem: Problem?
    public private(set) var isChanging = false

    /// Awaited right before macOS shows the password dialog, which blocks the main thread:
    /// an open menu must be gone by then, or it would keep the keyboard from the dialog.
    @ObservationIgnored public var willAskForPassword: @MainActor () async -> Void = {}

    @ObservationIgnored private let backend: any SleepBackend
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let settleDelay: Duration

    public init(backend: any SleepBackend, defaults: UserDefaults = .standard, settleDelay: Duration = .milliseconds(100)) {
        self.backend = backend
        self.defaults = defaults
        self.settleDelay = settleDelay
        isAwake = backend.isSleepDisabled()
    }

    /// The last choice made with the switch; `nil` before the first one.
    public private(set) var choice: Bool? {
        get { defaults.object(forKey: Self.choiceKey) as? Bool }
        set { defaults.set(newValue, forKey: Self.choiceKey) }
    }

    /// Whether uninstalling has anything to undo as root.
    public var needsCleanup: Bool { backend.hasPermission || isAwake != false }

    public func refresh() {
        guard !isChanging else { return }
        isAwake = backend.isSleepDisabled()
        if isAwake == choice { problem = nil }
    }

    /// At launch: adopt the current state the first time, otherwise restore the last
    /// choice if something (a restart, another tool) changed it. Never prompts.
    public func restoreChoice() async {
        refresh()
        guard let choice else {
            self.choice = isAwake
            return
        }
        guard isAwake != choice else { return }
        await change(to: choice, canAskForPassword: false)
    }

    /// The switch. Asks for the password only when the sudo rule is not installed yet.
    public func setAwake(_ awake: Bool) async {
        await change(to: awake, canAskForPassword: true)
    }

    /// Restores normal sleep and removes the sudo rule.
    public func uninstall() throws(AuthorizationError) {
        if needsCleanup { try backend.removePermission() }
        defaults.removeObject(forKey: Self.choiceKey)
        isAwake = backend.isSleepDisabled()
        problem = nil
    }

    private func change(to awake: Bool, canAskForPassword: Bool) async {
        guard !isChanging else { return }
        isChanging = true
        defer { isChanging = false }

        var ran = await backend.setSleepDisabled(awake)
        if !ran {
            guard canAskForPassword else {
                finish(problem: .needsPermission)
                return
            }
            await willAskForPassword()
            do {
                try backend.installPermission()
            } catch {
                switch error {
                case .cancelled: finish(problem: problem)
                case .failed(let message): finish(problem: .failed(message))
                }
                return
            }
            ran = await backend.setSleepDisabled(awake)
        }
        guard ran, await settles(to: awake) else {
            finish(problem: .notApplied)
            return
        }
        choice = awake
        finish(problem: nil)
    }

    private func finish(problem: Problem?) {
        isAwake = backend.isSleepDisabled()
        self.problem = problem
    }

    /// The registry can lag a moment behind pmset.
    private func settles(to awake: Bool) async -> Bool {
        for _ in 0..<20 {
            if backend.isSleepDisabled() == awake { return true }
            try? await Task.sleep(for: settleDelay)
        }
        return false
    }
}
