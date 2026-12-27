import Foundation
import IOKit

/// Reads the setting from the power management root domain and changes it with
/// `sudo -n pmset`, which the ``SudoRule`` allows without a password.
@MainActor
public final class SystemSleepBackend: SleepBackend {
    /// Shown by macOS above the password field.
    public struct Prompts: Sendable {
        public var install: String
        public var uninstall: String

        public init(install: String, uninstall: String) {
            self.install = install
            self.uninstall = uninstall
        }
    }

    private let rule: SudoRule
    private let prompts: Prompts

    public init(prompts: Prompts, rule: SudoRule = SudoRule()) {
        self.prompts = prompts
        self.rule = rule
    }

    public func isSleepDisabled() -> Bool? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        let value = IORegistryEntryCreateCFProperty(service, "SleepDisabled" as CFString, kCFAllocatorDefault, 0)
        // The key can be missing on a Mac where the setting was never changed.
        return (value?.takeRetainedValue() as? Bool) ?? false
    }

    public func setSleepDisabled(_ disabled: Bool) async -> Bool {
        let arguments = ["-n", SudoRule.pmset] + SudoRule.arguments(disabled: disabled)
        return await Self.run("/usr/bin/sudo", arguments)
    }

    public var hasPermission: Bool { FileManager.default.fileExists(atPath: rule.path) }

    public func installPermission() throws(AuthorizationError) {
        try runAsAdministrator(rule.installScript(), prompt: prompts.install)
    }

    public func removePermission() throws(AuthorizationError) {
        try runAsAdministrator(rule.uninstallScript, prompt: prompts.uninstall)
    }

    /// In-process AppleScript, so the password dialog carries this app's name. The dialog
    /// belongs to macOS: the app never sees the password.
    private func runAsAdministrator(_ script: String, prompt: String) throws(AuthorizationError) {
        let source = "do shell script \(Self.appleScriptLiteral(script)) "
            + "with prompt \(Self.appleScriptLiteral(prompt)) with administrator privileges"
        var error: NSDictionary?
        NSAppleScript(source: source)?.executeAndReturnError(&error)
        guard let error else { return }
        if error[NSAppleScript.errorNumber] as? Int == -128 { throw .cancelled }
        throw .failed(error[NSAppleScript.errorMessage] as? String ?? "unknown error")
    }

    nonisolated static func appleScriptLiteral(_ text: String) -> String {
        let escaped = text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    nonisolated private static func run(_ path: String, _ arguments: [String]) async -> Bool {
        await withCheckedContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = arguments
            process.standardInput = FileHandle.nullDevice
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            process.terminationHandler = { @Sendable in continuation.resume(returning: $0.terminationStatus == 0) }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                continuation.resume(returning: false)
            }
        }
    }
}
