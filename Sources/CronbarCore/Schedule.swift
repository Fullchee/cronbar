/// Plain-words summary of when a launchd job runs, read from its plist.
public enum Schedule {
    internal static let secondsPerMinute = 60
    internal static let secondsPerHour = 3_600
    internal static let secondsPerDay = 86_400
    // launchd accepts both 0 and 7 for Sunday.
    private static let weekdayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    private static let monthNames = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ]

    /// When the job runs, e.g. `daily 09:00`, `every 30 min` or `on demand`.
    public static func words(for plist: [String: Any]) -> String {
        if let calendar = plist["StartCalendarInterval"] {
            return calendarWords(calendar)
        }
        if let interval = plist["StartInterval"] as? Int {
            return intervalWords(seconds: interval)
        }
        if plist["WatchPaths"] != nil || plist["QueueDirectories"] != nil {
            return "on file change"
        }
        // KeepAlive is either a bool or a dict of conditions; any dict keeps the job alive.
        if let keepAlive = plist["KeepAlive"], (keepAlive as? Bool) != false {
            return "always running"
        }
        if plist["RunAtLoad"] as? Bool == true {
            return "at login"
        }
        return "on demand"
    }

    /// A `StartInterval` in the largest whole unit, e.g. `every 2 h`.
    public static func intervalWords(seconds: Int) -> String {
        switch seconds {
        case secondsPerDay:
            "every day"

        case let days where days > 0 && days.isMultiple(of: secondsPerDay):
            "every \(days / secondsPerDay) days"

        case secondsPerHour:
            "every hour"

        case let hours where hours > 0 && hours.isMultiple(of: secondsPerHour):
            "every \(hours / secondsPerHour) h"

        case let minutes where minutes > 0 && minutes.isMultiple(of: secondsPerMinute):
            "every \(minutes / secondsPerMinute) min"

        default:
            "every \(seconds) s"
        }
    }

    internal static func calendarWords(_ value: Any) -> String {
        guard let entries = value as? [[String: Any]] else {
            return entryWords(value as? [String: Any] ?? [:])
        }
        let words = entries.map(entryWords)
        guard let first = words.first, let last = words.last else {
            return "on demand"
        }
        if words.count == 1 {
            return first
        }
        let kinds = Set(words.map(kind))
        if kinds.count == 1 {
            return "\(first) … \(last.drop { $0 != " " }.dropFirst()) (\(words.count)×)"
        }
        return "\(words.count) schedules, first: \(first)"
    }

    internal static func entryWords(_ entry: [String: Any]) -> String {
        let minute = entry["Minute"] as? Int
        let hour = entry["Hour"] as? Int
        let day = entry["Day"] as? Int
        let weekday = entry["Weekday"] as? Int
        let month = entry["Month"] as? Int

        let time: String? =
            switch (hour, minute) {
            case (let hour?, let minute?):
                "\(twoDigits(hour)):\(twoDigits(minute))"

            case (let hour?, nil):
                "each min of \(twoDigits(hour)):xx"

            case (nil, let minute?):
                ":\(twoDigits(minute))"

            case (nil, nil):
                nil
            }
        let parts: [String?]
        if let month {
            parts = ["yearly", monthName(month), day.map(String.init), weekday.map(weekdayName), time]
        } else if let day {
            parts = ["monthly day \(day)", weekday.map(weekdayName), time]
        } else if let weekday {
            parts = ["weekly", weekdayName(weekday), time]
        } else if hour != nil {
            parts = ["daily", time]
        } else if minute != nil {
            parts = ["hourly at", time]
        } else {
            parts = ["every minute"]
        }
        return parts.compactMap(\.self).joined(separator: " ")
    }

    private static func kind(_ words: String) -> Substring {
        words.prefix { $0 != " " }
    }

    // String(format:) takes C varargs, which strict memory safety rejects.
    internal static func twoDigits(_ number: Int) -> String {
        let digits = String(number)
        return digits.count == 1 ? "0" + digits : digits
    }

    private static func weekdayName(_ number: Int) -> String {
        weekdayNames.indices.contains(number) ? weekdayNames[number] : "day\(number)"
    }

    // launchd numbers months from 1.
    private static func monthName(_ number: Int) -> String {
        monthNames.indices.contains(number - 1) ? monthNames[number - 1] : "month\(number)"
    }
}
