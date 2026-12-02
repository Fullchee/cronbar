import CronbarCore
import Foundation
import Testing

@Suite
internal struct OpenAtLoginDefaultTests {
    private struct RegisterFailed: Error {}

    private let defaults: UserDefaults

    internal init() throws {
        let suite = "OpenAtLoginDefaultTests.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
    }

    @Test
    internal func firstLaunchRegisters() {
        var registrations = 0
        OpenAtLoginDefault.apply(defaults: defaults) { registrations += 1 }
        #expect(registrations == 1)
    }

    @Test
    internal func laterLaunchesLeaveTheUserChoiceAlone() {
        var registrations = 0
        OpenAtLoginDefault.apply(defaults: defaults) { registrations += 1 }
        OpenAtLoginDefault.apply(defaults: defaults) { registrations += 1 }
        #expect(registrations == 1)
    }

    @Test
    internal func failedRegistrationRetriesNextLaunch() {
        #expect(throws: RegisterFailed.self) {
            try OpenAtLoginDefault.apply(defaults: defaults) { throw RegisterFailed() }
        }
        var registrations = 0
        OpenAtLoginDefault.apply(defaults: defaults) { registrations += 1 }
        #expect(registrations == 1)
    }
}
