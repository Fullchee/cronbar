import CronbarCore
import Testing

@Suite
internal struct JobStateTests {
    @Test(arguments: [
        ("loaded-exit0", JobState(isLoaded: true, lastExit: .code(0))),
        ("loaded-never", JobState(isLoaded: true, lastExit: .neverRan)),
        ("loaded-exit78", JobState(isLoaded: true, lastExit: .code(78))),
        ("loaded-signal", JobState(isLoaded: true, lastExit: .signal)),
        ("not-found", JobState(isLoaded: false, lastExit: .unknown)),
    ])
    internal func parse(fixture: String, expected: JobState) throws {
        #expect(JobState.parse(launchctlPrint: try Fixture.launchctlPrint(fixture)) == expected)
    }

    @Test
    internal func emptyOutputIsNotLoaded() {
        #expect(JobState.parse(launchctlPrint: "") == JobState(isLoaded: false, lastExit: .unknown))
    }

    @Test
    internal func nestedBlocksDoNotCountAsLoadedLines() {
        let output = "gui/501/x = {\n\tevent triggers = {\n\t\tfoo = {\n\t\t}\n\t}\n\tlast exit code = 1\n}\n"
        #expect(JobState.parse(launchctlPrint: output) == JobState(isLoaded: true, lastExit: .code(1)))
    }

    @Test
    internal func unreadableExitCodeIsUnknown() {
        let output = "gui/501/x = {\n\tlast exit code = weird\n}\n"
        #expect(JobState.parse(launchctlPrint: output).lastExit == .unknown)
    }

    @Test(arguments: [
        (JobState(isLoaded: true, lastExit: .code(1)), true),
        (JobState(isLoaded: true, lastExit: .signal), true),
        (JobState(isLoaded: true, lastExit: .code(0)), false),
        (JobState(isLoaded: true, lastExit: .neverRan), false),
        (JobState(isLoaded: true, lastExit: .unknown), false),
        (JobState(isLoaded: false, lastExit: .code(1)), false),
    ])
    internal func onlyRealNonZeroExitsOfLoadedJobsAreFailures(state: JobState, isFailure: Bool) {
        #expect(state.isFailure == isFailure)
    }
}
