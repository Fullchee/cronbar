import CronbarCore
import Foundation
import Testing

@Suite
internal struct JobLoaderTests {
    private let jobs: [Job]

    internal init() throws {
        jobs = JobLoader(
            agentsDirectory: try Fixture.plistDirectory(), printJob: Self.fakePrint
        ).load()
    }

    private static func fakePrint(_ label: String) -> String {
        let name =
            switch label {
            case "com.example.daily":
                "loaded-exit78"

            case "com.example.interval-30m":
                "loaded-exit0"

            default:
                "not-found"
            }
        return (try? Fixture.launchctlPrint(name)) ?? ""
    }

    private func job(_ label: String) throws -> Job {
        try #require(jobs.first { $0.label == label })
    }

    @Test
    internal func hidesVendorAgents() {
        #expect(!jobs.contains { $0.label == "com.apple.something" })
        #expect(jobs.count == 15)
        #expect(JobLoader.isHidden("homebrew.mxcl.postgresql"))
        #expect(JobLoader.isHidden("sh.brew.roborev"))
        #expect(!JobLoader.isHidden("sh.brew.other-tool"))
        #expect(!JobLoader.isHidden("com.example.daily"))
    }

    @Test
    internal func summariesShowStateScheduleAndExit() throws {
        #expect(try job("com.example.daily").summary == "com.example.daily  ·  on · daily 09:00 · exit 78")
        #expect(
            try job("com.example.interval-30m").summary == "com.example.interval-30m  ·  on · every 30 min · exit 0")
        #expect(try job("com.example.hourly").summary == "com.example.hourly  ·  off · hourly at :05 · not loaded")
    }

    @Test
    internal func statusFollowsState() throws {
        #expect(try job("com.example.daily").status == .failing)
        #expect(try job("com.example.interval-30m").status == .on)
        #expect(try job("com.example.hourly").status == .off)
    }

    @Test
    internal func iconsFollowStatus() {
        #expect(JobStatus.on.systemImage == "circle.fill")
        #expect(JobStatus.off.systemImage == "circle.fill")
        #expect(JobStatus.failing.systemImage == "exclamationmark.circle.fill")
    }

    @Test
    internal func readsLogPaths() throws {
        let daily = try job("com.example.daily")
        #expect(daily.outLog == "/tmp/example out.log")
        #expect(daily.errorLog == "/tmp/example-err.log")
        #expect(try job("com.example.hourly").outLog == nil)
    }

    @Test
    internal func readsDescriptionAndCommand() throws {
        let daily = try job("com.example.daily")
        #expect(daily.serviceDescription == "Backs up notes")
        #expect(daily.command == "/usr/local/bin/backup --quiet")
        #expect(daily.scheduleExplanation.first == "Runs every day at 9:00 AM")
        let hourly = try job("com.example.hourly")
        #expect(hourly.serviceDescription == nil)
        #expect(hourly.command == nil)
    }

    @Test
    internal func programReplacesFirstArgument() {
        #expect(JobLoader.command(in: ["Program": "/bin/sh"]) == "/bin/sh")
        #expect(
            JobLoader.command(in: ["Program": "/bin/sh", "ProgramArguments": ["sh", "-c", "date"]]) == "/bin/sh -c date"
        )
        #expect(
            JobLoader.command(in: ["ProgramArguments": ["/bin/sh", "-c", "cd ~/x && run"]])
                == "/bin/sh -c 'cd ~/x && run'")
        #expect(JobLoader.command(in: ["ProgramArguments": ["/bin/echo", "it's", ""]]) == "/bin/echo 'it'\\''s' ''")
        #expect(JobLoader.command(in: ["ProgramArguments": [""]]) == nil)
    }

    @Test
    internal func menuLineIsOneShortLine() {
        #expect(JobLoader.menuLine("short") == "short")
        #expect(JobLoader.menuLine("a\nb") == "a ⏎ b")
        #expect(JobLoader.menuLine(String(repeating: "x", count: 100), limit: 10) == "xxxxxxxxx…")
    }

    @Test
    internal func emptyFolderHasNoJobs() throws {
        let empty = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
        #expect(JobLoader(agentsDirectory: empty) { _ in "" }.load().isEmpty)
    }

    @Test
    internal func exitWordsForEachLastExit() {
        func summary(_ exit: LastExit) -> String {
            Job(
                label: "x",
                plistURL: URL(fileURLWithPath: "/x.plist"),
                schedule: "s",
                state: JobState(isLoaded: true, lastExit: exit)
            )
            .summary
        }
        #expect(summary(.neverRan).hasSuffix("not run yet"))
        #expect(summary(.signal).hasSuffix("killed by signal"))
        #expect(summary(.unknown).hasSuffix("exit unknown"))
    }

    @Test
    internal func actionsBuildLaunchctlArguments() throws {
        let daily = try job("com.example.daily")
        let path = daily.plistURL.path
        #expect(
            JobAction.runNow.launchctlArguments(for: daily, domain: "gui/501") == [
                "kickstart", "gui/501/com.example.daily",
            ])
        #expect(JobAction.turnOn.launchctlArguments(for: daily, domain: "gui/501") == ["bootstrap", "gui/501", path])
        #expect(JobAction.turnOff.launchctlArguments(for: daily, domain: "gui/501") == ["bootout", "gui/501", path])
    }
}
