import CronbarCore
import Foundation
import Testing

private let fixtures = Bundle.module.url(forResource: "Fixtures", withExtension: nil)!
private let plists = fixtures.appending(path: "plists")

private func plist(_ name: String) throws -> [String: Any] {
    let data = try Data(contentsOf: plists.appending(path: "\(name).plist"))
    return try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
}

private func launchctlPrint(_ name: String) throws -> String {
    try String(contentsOf: fixtures.appending(path: "launchctl/\(name).txt"), encoding: .utf8)
}

@Suite struct ScheduleTests {
    @Test(arguments: [
        ("daily", "daily 09:00"),
        ("hourly", "hourly at :05"),
        ("weekly", "weekly Mon 08:30"),
        ("monthly", "monthly day 1 06:00"),
        ("yearly", "yearly Dec 25 07:00"),
        ("every-minute", "every minute"),
        ("calendar-array", "daily 09:15 … 17:15 (3×)"),
        ("calendar-mixed", "2 schedules, first: daily 09:00"),
        ("interval-30m", "every 30 min"),
        ("interval-2h", "every 2 h"),
        ("interval-90s", "every 90 s"),
        ("run-at-load", "at login"),
        ("keep-alive", "always running"),
        ("watch", "on file change"),
        ("on-demand", "on demand"),
    ])
    func words(fixture: String, expected: String) throws {
        #expect(Schedule.words(for: try plist(fixture)) == expected)
    }

    private static let wakeNote = "If the Mac is asleep then, it runs once when it wakes."

    @Test(arguments: [
        ("daily", ["Runs every day at 9:00 AM", wakeNote]),
        ("hourly", ["Runs at 5 past every hour", wakeNote]),
        ("weekly", ["Runs on Mondays at 8:30 AM", wakeNote]),
        ("monthly", ["Runs on day 1 of each month at 6:00 AM", wakeNote]),
        ("yearly", ["Runs on December 25 each year at 7:00 AM", wakeNote]),
        ("every-minute", ["Runs every minute", wakeNote]),
        ("calendar-array", ["Runs every day at 9:15 AM, 12:15 PM and 5:15 PM", wakeNote]),
        ("calendar-mixed", ["Runs on 2 schedules, the first every day at 9:00 AM", wakeNote]),
        ("interval-30m", ["Runs every 30 minutes, counted from when it loads."]),
        ("interval-2h", ["Runs every 2 hours, counted from when it loads."]),
        ("interval-90s", ["Runs every 90 seconds, counted from when it loads."]),
        ("run-at-load", ["Runs once at login."]),
        ("keep-alive", ["Always running: launchd starts it and restarts it if it stops."]),
        ("watch", ["Runs whenever a watched file or folder changes."]),
        ("on-demand", ["Runs only when started by hand, such as with Run Now."]),
    ])
    func explanation(fixture: String, expected: [String]) throws {
        #expect(Schedule.explanation(for: try plist(fixture)) == expected)
    }

    @Test func explanationNotesLoginRuns() {
        #expect(Schedule.explanation(for: ["StartInterval": 3600, "RunAtLoad": true])
            == ["Runs every hour, counted from when it loads.", "Also runs once at login."])
        #expect(Schedule.explanation(for: ["WatchPaths": ["/tmp"], "RunAtLoad": true])
            == ["Runs whenever a watched file or folder changes.", "Also runs once at login."])
    }

    private func calendarLine(_ value: Any) -> String? {
        Schedule.explanation(for: ["StartCalendarInterval": value]).first
    }

    @Test func explanationCoversRareCalendarShapes() {
        #expect(calendarLine(["Hour": 0, "Minute": 0]) == "Runs every day at 12:00 AM")
        #expect(calendarLine(["Hour": 14]) == "Runs every minute from 2:00 PM to 2:59 PM")
        #expect(calendarLine(["Minute": 0]) == "Runs at the start of every hour")
        #expect(calendarLine(["Month": 3]) == "Runs every day in March every minute")
        #expect(calendarLine(["Day": 1, "Weekday": 0, "Hour": 12, "Minute": 30])
            == "Runs on day 1 of each month and on Sundays at 12:30 PM")
        #expect(calendarLine(["Weekday": 9, "Minute": 5]) == "Runs on weekday 9 at 5 past every hour")
        #expect(calendarLine((0..<6).map { ["Hour": $0 + 9, "Minute": 0] })
            == "Runs every day 6 times, from 9:00 AM to 2:00 PM")
        #expect(calendarLine([["Hour": 9, "Minute": 0]]) == "Runs every day at 9:00 AM")
    }

    @Test(arguments: [
        (86400, "every day"), (172800, "every 2 days"), (3600, "every hour"),
        (60, "every minute"), (45, "every 45 seconds"),
    ])
    func intervalExplanation(seconds: Int, phrase: String) {
        #expect(Schedule.explanation(for: ["StartInterval": seconds])
            == ["Runs \(phrase), counted from when it loads."])
    }

    @Test func intervalWordsCoverDaysAndSingleUnits() {
        #expect(Schedule.intervalWords(seconds: 86400) == "every day")
        #expect(Schedule.intervalWords(seconds: 172_800) == "every 2 days")
        #expect(Schedule.intervalWords(seconds: 3600) == "every hour")
    }

    @Test func hourWithoutMinuteRunsEachMinuteOfThatHour() {
        #expect(Schedule.words(for: ["StartCalendarInterval": ["Hour": 3]]) == "daily each min of 03:xx")
    }

    @Test func sundayIsZeroOrSeven() {
        #expect(Schedule.words(for: ["StartCalendarInterval": ["Weekday": 7, "Hour": 1, "Minute": 0]]) == "weekly Sun 01:00")
    }

    @Test func emptyCalendarArrayIsOnDemand() {
        #expect(Schedule.words(for: ["StartCalendarInterval": [[String: Any]]()]) == "on demand")
    }

    @Test func keepAliveFalseFallsThrough() {
        #expect(Schedule.words(for: ["KeepAlive": false, "RunAtLoad": true]) == "at login")
    }

    @Test func keepAliveConditionsMeanAlwaysRunning() {
        #expect(Schedule.words(for: ["KeepAlive": ["SuccessfulExit": false]]) == "always running")
    }
}

@Suite struct JobStateTests {
    @Test(arguments: [
        ("loaded-exit0", JobState(isLoaded: true, lastExit: .code(0))),
        ("loaded-never", JobState(isLoaded: true, lastExit: .neverRan)),
        ("loaded-exit78", JobState(isLoaded: true, lastExit: .code(78))),
        ("loaded-signal", JobState(isLoaded: true, lastExit: .signal)),
        ("not-found", JobState(isLoaded: false, lastExit: .unknown)),
    ])
    func parse(fixture: String, expected: JobState) throws {
        #expect(JobState.parse(launchctlPrint: try launchctlPrint(fixture)) == expected)
    }

    @Test func emptyOutputIsNotLoaded() {
        #expect(JobState.parse(launchctlPrint: "") == JobState(isLoaded: false, lastExit: .unknown))
    }

    @Test func nestedBlocksDoNotCountAsLoadedLines() {
        let output = "gui/501/x = {\n\tevent triggers = {\n\t\tfoo = {\n\t\t}\n\t}\n\tlast exit code = 1\n}\n"
        #expect(JobState.parse(launchctlPrint: output) == JobState(isLoaded: true, lastExit: .code(1)))
    }

    @Test func unreadableExitCodeIsUnknown() {
        let output = "gui/501/x = {\n\tlast exit code = weird\n}\n"
        #expect(JobState.parse(launchctlPrint: output).lastExit == .unknown)
    }

    @Test func onlyRealNonZeroExitsOfLoadedJobsAreFailures() {
        #expect(JobState(isLoaded: true, lastExit: .code(1)).isFailure)
        #expect(JobState(isLoaded: true, lastExit: .signal).isFailure)
        #expect(!JobState(isLoaded: true, lastExit: .code(0)).isFailure)
        #expect(!JobState(isLoaded: true, lastExit: .neverRan).isFailure)
        #expect(!JobState(isLoaded: true, lastExit: .unknown).isFailure)
        #expect(!JobState(isLoaded: false, lastExit: .code(1)).isFailure)
    }
}

@Suite struct JobLoaderTests {
    private static func fakePrint(_ label: String) -> String {
        let name = switch label {
        case "com.example.daily": "loaded-exit78"
        case "com.example.interval-30m": "loaded-exit0"
        default: "not-found"
        }
        return (try? launchctlPrint(name)) ?? ""
    }

    private let jobs = JobLoader(agentsDirectory: plists, printJob: fakePrint).load()

    private func job(_ label: String) throws -> Job {
        try #require(jobs.first { $0.label == label })
    }

    @Test func hidesVendorAgents() {
        #expect(!jobs.contains { $0.label == "com.apple.something" })
        #expect(jobs.count == 15)
        #expect(JobLoader.isHidden("homebrew.mxcl.postgresql"))
        #expect(JobLoader.isHidden("sh.brew.roborev"))
        #expect(!JobLoader.isHidden("sh.brew.other-tool"))
        #expect(!JobLoader.isHidden("com.example.daily"))
    }

    @Test func summariesShowStateScheduleAndExit() throws {
        #expect(try job("com.example.daily").summary == "com.example.daily  ·  on · daily 09:00 · exit 78")
        #expect(try job("com.example.interval-30m").summary == "com.example.interval-30m  ·  on · every 30 min · exit 0")
        #expect(try job("com.example.hourly").summary == "com.example.hourly  ·  off · hourly at :05 · not loaded")
    }

    @Test func statusFollowsState() throws {
        #expect(try job("com.example.daily").status == .failing)
        #expect(try job("com.example.interval-30m").status == .on)
        #expect(try job("com.example.hourly").status == .off)
    }

    @Test func iconsFollowStatus() {
        #expect(JobStatus.on.systemImage == "circle.fill")
        #expect(JobStatus.off.systemImage == "circle.fill")
        #expect(JobStatus.failing.systemImage == "exclamationmark.circle.fill")
    }

    @Test func readsLogPaths() throws {
        let daily = try job("com.example.daily")
        #expect(daily.outLog == "/tmp/example out.log")
        #expect(daily.errorLog == "/tmp/example-err.log")
        #expect(try job("com.example.hourly").outLog == nil)
    }

    @Test func readsDescriptionAndCommand() throws {
        let daily = try job("com.example.daily")
        #expect(daily.serviceDescription == "Backs up notes")
        #expect(daily.command == "/usr/local/bin/backup --quiet")
        #expect(daily.scheduleExplanation.first == "Runs every day at 9:00 AM")
        let hourly = try job("com.example.hourly")
        #expect(hourly.serviceDescription == nil)
        #expect(hourly.command == nil)
    }

    @Test func programReplacesFirstArgument() {
        #expect(JobLoader.command(in: ["Program": "/bin/sh"]) == "/bin/sh")
        #expect(JobLoader.command(in: ["Program": "/bin/sh", "ProgramArguments": ["sh", "-c", "date"]]) == "/bin/sh -c date")
        #expect(JobLoader.command(in: ["ProgramArguments": ["/bin/sh", "-c", "cd ~/x && run"]]) == "/bin/sh -c 'cd ~/x && run'")
        #expect(JobLoader.command(in: ["ProgramArguments": ["/bin/echo", "it's", ""]]) == "/bin/echo 'it'\\''s' ''")
        #expect(JobLoader.command(in: ["ProgramArguments": [""]]) == nil)
    }

    @Test func menuLineIsOneShortLine() {
        #expect(JobLoader.menuLine("short") == "short")
        #expect(JobLoader.menuLine("a\nb") == "a ⏎ b")
        #expect(JobLoader.menuLine(String(repeating: "x", count: 100), limit: 10) == "xxxxxxxxx…")
    }

    @Test func emptyFolderHasNoJobs() throws {
        let empty = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true)
        #expect(JobLoader(agentsDirectory: empty, printJob: { _ in "" }).load().isEmpty)
    }

    @Test func exitWordsForEachLastExit() {
        func summary(_ exit: LastExit) -> String {
            Job(label: "x", plistURL: URL(fileURLWithPath: "/x.plist"), schedule: "s",
                state: JobState(isLoaded: true, lastExit: exit)).summary
        }
        #expect(summary(.neverRan).hasSuffix("not run yet"))
        #expect(summary(.signal).hasSuffix("killed by signal"))
        #expect(summary(.unknown).hasSuffix("exit unknown"))
    }

    @Test func actionsBuildLaunchctlArguments() throws {
        let daily = try job("com.example.daily")
        let path = daily.plistURL.path
        #expect(JobAction.runNow.launchctlArguments(for: daily, domain: "gui/501") == ["kickstart", "gui/501/com.example.daily"])
        #expect(JobAction.turnOn.launchctlArguments(for: daily, domain: "gui/501") == ["bootstrap", "gui/501", path])
        #expect(JobAction.turnOff.launchctlArguments(for: daily, domain: "gui/501") == ["bootout", "gui/501", path])
    }
}
