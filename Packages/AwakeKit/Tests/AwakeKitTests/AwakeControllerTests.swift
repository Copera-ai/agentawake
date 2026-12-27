@testable import AwakeKit
import Foundation
import Testing

@MainActor
private final class FakeBackend: SleepBackend {
    var disabled: Bool?
    var hasPermission: Bool
    var passwordResult: AuthorizationError?
    var ignoresChanges = false
    private(set) var prompts = 0
    private(set) var changes: [Bool] = []

    init(disabled: Bool? = false, hasPermission: Bool = true) {
        self.disabled = disabled
        self.hasPermission = hasPermission
    }

    func isSleepDisabled() -> Bool? { disabled }

    func setSleepDisabled(_ disabled: Bool) async -> Bool {
        guard hasPermission else { return false }
        changes.append(disabled)
        if !ignoresChanges { self.disabled = disabled }
        return true
    }

    func installPermission() throws(AuthorizationError) {
        prompts += 1
        if let passwordResult { throw passwordResult }
        hasPermission = true
    }

    func removePermission() throws(AuthorizationError) {
        prompts += 1
        if let passwordResult { throw passwordResult }
        hasPermission = false
        disabled = false
    }
}

@MainActor
struct AwakeControllerTests {
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "AwakeKitTests.\(UUID().uuidString)"))
    }

    private func make(_ backend: FakeBackend) -> AwakeController {
        AwakeController(backend: backend, defaults: defaults, settleDelay: .zero)
    }

    @Test func togglesWithoutPasswordOnceAllowed() async {
        let backend = FakeBackend()
        let controller = make(backend)
        await controller.setAwake(true)
        #expect(controller.isAwake == true)
        #expect(controller.choice == true)
        await controller.setAwake(false)
        #expect(controller.isAwake == false)
        #expect(controller.choice == false)
        #expect(backend.prompts == 0)
    }

    @Test func asksForThePasswordOnlyTheFirstTime() async {
        let backend = FakeBackend(hasPermission: false)
        let controller = make(backend)
        var warnings = 0
        controller.willAskForPassword = { warnings += 1 }
        await controller.setAwake(true)
        await controller.setAwake(false)
        await controller.setAwake(true)
        #expect(controller.isAwake == true)
        #expect(backend.prompts == 1)
        #expect(warnings == 1)
    }

    @Test func cancellingThePasswordChangesNothing() async {
        let backend = FakeBackend(hasPermission: false)
        backend.passwordResult = .cancelled
        let controller = make(backend)
        await controller.setAwake(true)
        #expect(controller.isAwake == false)
        #expect(controller.choice == nil)
        #expect(controller.problem == nil)
    }

    @Test func reportsWhenMacOSIgnoresTheSetting() async {
        let backend = FakeBackend()
        backend.ignoresChanges = true
        let controller = make(backend)
        await controller.setAwake(true)
        #expect(controller.isAwake == false)
        #expect(controller.problem == .notApplied)
        #expect(controller.choice == nil)
    }

    @Test(arguments: [true, false]) func firstLaunchAdoptsTheCurrentState(disabled: Bool) async {
        let backend = FakeBackend(disabled: disabled)
        let controller = make(backend)
        await controller.restoreChoice()
        #expect(controller.choice == disabled)
        #expect(backend.changes.isEmpty)
    }

    @Test(arguments: [true, false]) func launchRestoresTheLastChoice(choice: Bool) async {
        defaults.set(choice, forKey: AwakeController.choiceKey)
        let backend = FakeBackend(disabled: !choice)
        let controller = make(backend)
        await controller.restoreChoice()
        #expect(controller.isAwake == choice)
        #expect(backend.changes == [choice])
    }

    @Test func launchDoesNothingWhenAlreadyRight() async {
        defaults.set(true, forKey: AwakeController.choiceKey)
        let backend = FakeBackend(disabled: true)
        await make(backend).restoreChoice()
        #expect(backend.changes.isEmpty)
    }

    @Test func launchNeverPrompts() async {
        defaults.set(true, forKey: AwakeController.choiceKey)
        let backend = FakeBackend(hasPermission: false)
        let controller = make(backend)
        await controller.restoreChoice()
        #expect(backend.prompts == 0)
        #expect(controller.problem == .needsPermission)
        #expect(controller.choice == true)
        controller.refresh()
        #expect(controller.problem == .needsPermission)
    }

    @Test func uninstallRestoresSleep() async throws {
        let backend = FakeBackend()
        let controller = make(backend)
        await controller.setAwake(true)
        try controller.uninstall()
        #expect(controller.isAwake == false)
        #expect(controller.choice == nil)
        #expect(!controller.needsCleanup)
    }

    @Test func cancelledUninstallKeepsEverything() async {
        let backend = FakeBackend()
        let controller = make(backend)
        await controller.setAwake(true)
        backend.passwordResult = .cancelled
        #expect(throws: AuthorizationError.cancelled) { try controller.uninstall() }
        #expect(controller.isAwake == true)
        #expect(controller.choice == true)
    }
}
