/// What the controller needs from the system. The real one is ``SystemSleepBackend``.
@MainActor
public protocol SleepBackend {
    /// The live `disablesleep` setting, or `nil` when macOS does not report it.
    func isSleepDisabled() -> Bool?
    /// Changes the setting without ever prompting. `false` when the command was not allowed or failed.
    func setSleepDisabled(_ disabled: Bool) async -> Bool
    /// Asks for an administrator password and installs the sudo rule.
    func installPermission() throws(AuthorizationError)
    /// Asks for an administrator password, restores normal sleep and removes the sudo rule.
    func removePermission() throws(AuthorizationError)
    /// Whether the sudo rule is installed for this user.
    var hasPermission: Bool { get }
}

public enum AuthorizationError: Error, Equatable {
    case cancelled
    case failed(String)
}
