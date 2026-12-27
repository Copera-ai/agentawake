@testable import AwakeKit
import Foundation
import Testing

struct SudoRuleTests {
    @Test func allowsOnlyTheTwoCommands() {
        #expect(SudoRule(uid: 501).contents
            == "#501 ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 1, /usr/bin/pmset -a disablesleep 0")
    }

    @Test func fileNameIsOneSudoReads() {
        let name = URL(fileURLWithPath: SudoRule(uid: 501).path).lastPathComponent
        #expect(name == "copera-agentawake-501")
        #expect(!name.contains("."))
    }

    /// Runs the real script (visudo included) against a temporary folder, without root.
    @Test func installScriptWritesAValidatedRule() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "awake-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let rule = SudoRule(uid: 501, directory: folder.path)

        #expect(try shell(rule.installScript(owner: nil)) == 0)
        #expect(try String(contentsOfFile: rule.path, encoding: .utf8) == rule.contents + "\n")
        let mode = try FileManager.default.attributesOfItem(atPath: rule.path)[.posixPermissions] as? Int
        #expect(mode == 0o440)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["copera-agentawake-501"])
    }

    @Test func scriptsSurviveAppleScriptQuoting() throws {
        let script = SudoRule(uid: 501).installScript()
        let source = "return " + SystemSleepBackend.appleScriptLiteral(script)
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        #expect(error == nil)
        #expect(result?.stringValue == script)
    }

    private func shell(_ script: String) throws -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", script]
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus
    }
}
