extension Schedule {
    private static let maxListedTimes = 4
    private static let hoursPerHalfDay = 12
    private static let lastMinute = 59
    // launchd accepts both 0 and 7 for Sunday.
    private static let weekdayPlurals = [
        "Sundays", "Mondays", "Tuesdays", "Wednesdays", "Thursdays", "Fridays", "Saturdays", "Sundays",
    ]
    private static let monthFullNames = [
        "January", "February", "March", "April", "May", "June", "July",
        "August", "September", "October", "November", "December",
    ]

    /// Full sentences on how often a job runs, for its submenu: the main rule first, then notes.
    public static func explanation(for plist: [String: Any]) -> [String] {
        let loginNote = plist["RunAtLoad"] as? Bool == true ? ["Also runs once at login."] : []
        if let calendar = plist["StartCalendarInterval"] {
            // launchd runs a missed calendar job once on wake; StartInterval jobs skip missed runs.
            return [calendarSentence(calendar), "If the Mac is asleep then, it runs once when it wakes."] + loginNote
        }
        if let interval = plist["StartInterval"] as? Int {
            return ["Runs \(intervalPhrase(seconds: interval)), counted from when it loads."] + loginNote
        }
        if plist["WatchPaths"] != nil || plist["QueueDirectories"] != nil {
            return ["Runs whenever a watched file or folder changes."] + loginNote
        }
        if let keepAlive = plist["KeepAlive"], (keepAlive as? Bool) != false {
            return ["Always running: launchd starts it and restarts it if it stops."]
        }
        if !loginNote.isEmpty {
            return ["Runs once at login."]
        }
        return ["Runs only when started by hand, such as with Run Now."]
    }

    private static func intervalPhrase(seconds: Int) -> String {
        switch seconds {
        case secondsPerDay:
            "every day"

        case let days where days > 0 && days.isMultiple(of: secondsPerDay):
            "every \(days / secondsPerDay) days"

        case secondsPerHour:
            "every hour"

        case let hours where hours > 0 && hours.isMultiple(of: secondsPerHour):
            "every \(hours / secondsPerHour) hours"

        case secondsPerMinute:
            "every minute"

        case let minutes where minutes > 0 && minutes.isMultiple(of: secondsPerMinute):
            "every \(minutes / secondsPerMinute) minutes"

        default:
            "every \(seconds) seconds"
        }
    }

    private static func calendarSentence(_ value: Any) -> String {
        guard let entries = value as? [[String: Any]] else {
            return "Runs " + entryPhrase(value as? [String: Any] ?? [:])
        }
        guard let first = entries.first, entries.count > 1 else {
            return "Runs " + entryPhrase(entries.first ?? [:])
        }
        let days = Set(entries.map(dayPhrase))
        let times = entries.compactMap(clockTime)
        guard days.count == 1, times.count == entries.count, let firstTime = times.first, let lastTime = times.last
        else {
            return "Runs on \(entries.count) schedules, the first " + entryPhrase(first)
        }
        let when =
            times.count <= maxListedTimes
            ? "at " + listed(times)
            : "\(times.count) times, from \(firstTime) to \(lastTime)"
        return "Runs " + [days.first.flatMap(\.self), when].compactMap(\.self).joined(separator: " ")
    }

    private static func entryPhrase(_ entry: [String: Any]) -> String {
        [dayPhrase(entry), timePhrase(entry)].compactMap(\.self).joined(separator: " ")
    }

    private static func dayPhrase(_ entry: [String: Any]) -> String? {
        let day = entry["Day"] as? Int
        var parts: [String] = []
        if let month = (entry["Month"] as? Int).map(monthFullName) {
            parts.append(day.map { "on \(month) \($0) each year" } ?? "every day in \(month)")
        } else if let day {
            parts.append("on day \(day) of each month")
        }
        if let weekday = (entry["Weekday"] as? Int).map(weekdayPlural) {
            parts.append("on \(weekday)")
        }
        if parts.isEmpty, entry["Hour"] is Int, entry["Minute"] is Int {
            return "every day"
        }
        return parts.isEmpty ? nil : parts.joined(separator: " and ")
    }

    private static func timePhrase(_ entry: [String: Any]) -> String {
        switch (entry["Hour"] as? Int, entry["Minute"] as? Int) {
        case (let hour?, let minute?):
            "at \(clock(hour, minute))"

        case (let hour?, nil):
            "every minute from \(clock(hour, 0)) to \(clock(hour, lastMinute))"

        case (nil, let minute?):
            minute == 0 ? "at the start of every hour" : "at \(minute) past every hour"

        case (nil, nil):
            "every minute"
        }
    }

    private static func clockTime(_ entry: [String: Any]) -> String? {
        guard let hour = entry["Hour"] as? Int, let minute = entry["Minute"] as? Int else {
            return nil
        }
        return clock(hour, minute)
    }

    private static func clock(_ hour: Int, _ minute: Int) -> String {
        let halfDayHour = hour % hoursPerHalfDay
        let shownHour = halfDayHour == 0 ? hoursPerHalfDay : halfDayHour
        return "\(shownHour):\(twoDigits(minute)) \(hour < hoursPerHalfDay ? "AM" : "PM")"
    }

    private static func listed(_ items: [String]) -> String {
        guard let last = items.last, items.count > 1 else {
            return items.first ?? ""
        }
        return items.dropLast().joined(separator: ", ") + " and " + last
    }

    private static func weekdayPlural(_ number: Int) -> String {
        weekdayPlurals.indices.contains(number) ? weekdayPlurals[number] : "weekday \(number)"
    }

    // launchd numbers months from 1.
    private static func monthFullName(_ number: Int) -> String {
        monthFullNames.indices.contains(number - 1) ? monthFullNames[number - 1] : "month \(number)"
    }
}
