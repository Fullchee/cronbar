import Foundation

extension Schedule {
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

    private static func intervalPhrase(seconds s: Int) -> String {
        switch s {
        case 86400: "every day"
        case let s where s > 0 && s % 86400 == 0: "every \(s / 86400) days"
        case 3600: "every hour"
        case let s where s > 0 && s % 3600 == 0: "every \(s / 3600) hours"
        case 60: "every minute"
        case let s where s > 0 && s % 60 == 0: "every \(s / 60) minutes"
        default: "every \(s) seconds"
        }
    }

    private static func calendarSentence(_ value: Any) -> String {
        guard let entries = value as? [[String: Any]] else {
            return "Runs " + entryPhrase(value as? [String: Any] ?? [:])
        }
        guard entries.count > 1 else {
            return "Runs " + entryPhrase(entries.first ?? [:])
        }
        let days = Set(entries.map(dayPhrase))
        let times = entries.compactMap(clockTime)
        if days.count == 1, let day = days.first, times.count == entries.count {
            let when =
                times.count <= 4
                ? "at " + listed(times)
                : "\(times.count) times, from \(times[0]) to \(times[times.count - 1])"
            return "Runs " + [day, when].compactMap { $0 }.joined(separator: " ")
        }
        return "Runs on \(entries.count) schedules, the first " + entryPhrase(entries[0])
    }

    private static func entryPhrase(_ entry: [String: Any]) -> String {
        [dayPhrase(entry), timePhrase(entry)].compactMap { $0 }.joined(separator: " ")
    }

    private static func dayPhrase(_ entry: [String: Any]) -> String? {
        let day = entry["Day"] as? Int
        let weekday = (entry["Weekday"] as? Int).map(weekdaysName)
        var parts: [String] = []
        if let month = (entry["Month"] as? Int).map(monthName) {
            parts.append(day.map { "on \(month) \($0) each year" } ?? "every day in \(month)")
        } else if let day {
            parts.append("on day \(day) of each month")
        }
        if let weekday {
            parts.append("on \(weekday)")
        }
        if parts.isEmpty, entry["Hour"] is Int, entry["Minute"] is Int {
            return "every day"
        }
        return parts.isEmpty ? nil : parts.joined(separator: " and ")
    }

    private static func timePhrase(_ entry: [String: Any]) -> String {
        switch (entry["Hour"] as? Int, entry["Minute"] as? Int) {
        case (let h?, let m?): "at \(clock(h, m))"
        case (let h?, nil): "every minute from \(clock(h, 0)) to \(clock(h, 59))"
        case (nil, let m?): m == 0 ? "at the start of every hour" : "at \(m) past every hour"
        case (nil, nil): "every minute"
        }
    }

    private static func clockTime(_ entry: [String: Any]) -> String? {
        guard let h = entry["Hour"] as? Int, let m = entry["Minute"] as? Int else { return nil }
        return clock(h, m)
    }

    private static func clock(_ hour: Int, _ minute: Int) -> String {
        let h12 = hour % 12 == 0 ? 12 : hour % 12
        return String(format: "%d:%02d %@", h12, minute, hour < 12 ? "AM" : "PM")
    }

    private static func listed(_ items: [String]) -> String {
        guard let last = items.last, items.count > 1 else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " and " + last
    }

    private static func weekdaysName(_ n: Int) -> String {
        // launchd accepts both 0 and 7 for Sunday.
        let names = ["Sundays", "Mondays", "Tuesdays", "Wednesdays", "Thursdays", "Fridays", "Saturdays", "Sundays"]
        return names.indices.contains(n) ? names[n] : "weekday \(n)"
    }

    private static func monthName(_ n: Int) -> String {
        let names = [
            "January", "February", "March", "April", "May", "June", "July",
            "August", "September", "October", "November", "December",
        ]
        return (1...12).contains(n) ? names[n - 1] : "month \(n)"
    }
}
