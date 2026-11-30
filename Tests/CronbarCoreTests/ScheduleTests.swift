import CronbarCore
import Testing

@Suite
internal struct ScheduleTests {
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
    internal func words(fixture: String, expected: String) throws {
        #expect(Schedule.words(for: try Fixture.plist(fixture)) == expected)
    }

    @Test(arguments: [
        (86_400, "every day"),
        (172_800, "every 2 days"),
        (3_600, "every hour"),
    ])
    internal func intervalWordsCoverDaysAndSingleUnits(seconds: Int, expected: String) {
        #expect(Schedule.intervalWords(seconds: seconds) == expected)
    }

    @Test
    internal func hourWithoutMinuteRunsEachMinuteOfThatHour() {
        #expect(Schedule.words(for: ["StartCalendarInterval": ["Hour": 3]]) == "daily each min of 03:xx")
    }

    @Test
    internal func sundayIsZeroOrSeven() {
        let plist = ["StartCalendarInterval": ["Weekday": 7, "Hour": 1, "Minute": 0]]
        #expect(Schedule.words(for: plist) == "weekly Sun 01:00")
    }

    @Test
    internal func outOfRangeNumbersKeepTheirValue() {
        #expect(Schedule.words(for: ["StartCalendarInterval": ["Weekday": 9]]) == "weekly day9")
        #expect(Schedule.words(for: ["StartCalendarInterval": ["Month": 13]]) == "yearly month13")
        #expect(Schedule.words(for: ["StartCalendarInterval": ["Month": 0]]) == "yearly month0")
    }

    @Test
    internal func emptyCalendarArrayIsOnDemand() {
        #expect(Schedule.words(for: ["StartCalendarInterval": [[String: Any]]()]) == "on demand")
    }

    @Test
    internal func keepAliveFalseFallsThrough() {
        #expect(Schedule.words(for: ["KeepAlive": false, "RunAtLoad": true]) == "at login")
    }

    @Test
    internal func keepAliveConditionsMeanAlwaysRunning() {
        #expect(Schedule.words(for: ["KeepAlive": ["SuccessfulExit": false]]) == "always running")
    }
}
