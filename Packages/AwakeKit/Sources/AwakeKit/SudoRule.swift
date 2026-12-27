import Foundation

/// The sudo rule that lets one user run exactly two commands without a password:
/// `pmset -a disablesleep 1` and `pmset -a disablesleep 0`.
public struct SudoRule: Sendable {
    public static let pmset = "/usr/bin/pmset"
    public static let systemDirectory = "/private/etc/sudoers.d"

    public let uid: uid_t
    public let directory: String

    public init(uid: uid_t = getuid(), directory: String = SudoRule.systemDirectory) {
        self.uid = uid
        self.directory = directory
    }

    /// Per user, so two accounts on one Mac do not overwrite each other's rule.
    /// sudo ignores files whose name contains a dot, so this one must not.
    public var path: String { "\(directory)/copera-agentawake-\(uid)" }

    public static func arguments(disabled: Bool) -> [String] {
        ["-a", "disablesleep", disabled ? "1" : "0"]
    }

    /// `#uid` instead of the account name: nothing to escape.
    public var contents: String {
        let commands = [true, false]
            .map { ([Self.pmset] + Self.arguments(disabled: $0)).joined(separator: " ") }
            .joined(separator: ", ")
        return "#\(uid) ALL=(root) NOPASSWD: \(commands)"
    }

    /// Root shell script: write next to the target, validate with visudo, then move into
    /// place, so a bad rule can never break sudo. The temporary name has a dot, so sudo
    /// skips it. `owner` is `nil` only in tests, which do not run as root.
    public func installScript(owner: String? = "root:wheel") -> String {
        var lines = [
            "set -e",
            "umask 077",
            "t=$(/usr/bin/mktemp '\(path).XXXXXX')",
            "trap '/bin/rm -f \"$t\"' EXIT",
            "/usr/bin/printf '%s\\n' '\(contents)' > \"$t\"",
        ]
        if let owner { lines.append("/usr/sbin/chown \(owner) \"$t\"") }
        lines += [
            "/bin/chmod 0440 \"$t\"",
            "/usr/sbin/visudo -cf \"$t\" > /dev/null",
            "/bin/mv -f \"$t\" '\(path)'",
        ]
        return lines.joined(separator: "\n")
    }

    /// Root shell script: normal sleep first, then drop the rule.
    public var uninstallScript: String {
        """
        set -e
        \(Self.pmset) \(Self.arguments(disabled: false).joined(separator: " "))
        /bin/rm -f '\(path)'
        """
    }
}
