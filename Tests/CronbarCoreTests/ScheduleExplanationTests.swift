import CronbarCore
import Testing

@Suite
internal struct ScheduleExplanationTests {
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
    internal func explanation(fixture: String, expected: [String]) throws {
        #expect(Schedule.explanation(for: try Fixture.plist(fixture)) == expected)
    }

    @Test
    internal func notesLoginRuns() {
        #expect(
            Schedule.explanation(for: ["StartInterval": 3_600, "RunAtLoad": true])
                == ["Runs every hour, counted from when it loads.", "Also runs once at login."])
        #expect(
            Schedule.explanation(for: ["WatchPaths": ["/tmp"], "RunAtLoad": true])
                == ["Runs whenever a watched file or folder changes.", "Also runs once at login."])
    }

    @Test
    internal func coversRareCalendarShapes() {
        func calendarLine(_ value: Any) -> String? {
            Schedule.explanation(for: ["StartCalendarInterval": value]).first
        }
        #expect(calendarLine(["Hour": 0, "Minute": 0]) == "Runs every day at 12:00 AM")
        #expect(calendarLine(["Hour": 14]) == "Runs every minute from 2:00 PM to 2:59 PM")
        #expect(calendarLine(["Minute": 0]) == "Runs at the start of every hour")
        #expect(calendarLine(["Month": 3]) == "Runs every day in March every minute")
        #expect(
            calendarLine(["Day": 1, "Weekday": 0, "Hour": 12, "Minute": 30])
                == "Runs on day 1 of each month and on Sundays at 12:30 PM")
        #expect(calendarLine(["Weekday": 9, "Minute": 5]) == "Runs on weekday 9 at 5 past every hour")
        #expect(
            calendarLine((0..<6).map { ["Hour": $0 + 9, "Minute": 0] })
                == "Runs every day 6 times, from 9:00 AM to 2:00 PM")
        #expect(calendarLine([["Hour": 9, "Minute": 0]]) == "Runs every day at 9:00 AM")
    }

    @Test(arguments: [
        (86_400, "every day"),
        (172_800, "every 2 days"),
        (3_600, "every hour"),
        (60, "every minute"),
        (45, "every 45 seconds"),
    ])
    internal func intervalExplanation(seconds: Int, phrase: String) {
        #expect(
            Schedule.explanation(for: ["StartInterval": seconds]) == ["Runs \(phrase), counted from when it loads."])
    }
}
