public import Foundation

/// One launchd job from a plist in the LaunchAgents folder.
public struct Job: Identifiable, Equatable, Sendable {
    /// The plist's `Label`, unique per domain.
    public var label: String
    /// Where the job's plist lives.
    public var plistURL: URL
    /// When the job runs, in plain words such as `daily 09:00`.
    public var schedule: String
    /// Full sentences on how often the job runs, for its submenu.
    public var scheduleExplanation: [String]
    /// launchd ignores this key, so it's free text for people.
    public var serviceDescription: String?
    /// The shell-quoted command line launchd runs.
    public var command: String?
    /// The `StandardOutPath` log file.
    public var outLog: String?
    /// The `StandardErrorPath` log file.
    public var errorLog: String?
    /// Load state and last exit, from `launchctl print`.
    public var state: JobState

    /// The label, which launchd keeps unique.
    public var id: String { label }

    /// Menu row, e.g. `com.me.backup  ·  on · daily 09:00 · exit 0`.
    public var summary: String {
        "\(label)  ·  \(state.isLoaded ? "on" : "off") · \(schedule) · \(exitWords)"
    }

    /// The dot shown next to the job in the menu.
    public var status: JobStatus {
        if !state.isLoaded {
            return .off
        }
        return state.isFailure ? .failing : .on
    }

    internal var exitWords: String {
        guard state.isLoaded else {
            return "not loaded"
        }
        return switch state.lastExit {
        case .code(let code):
            "exit \(code)"

        case .neverRan:
            "not run yet"

        case .signal:
            "killed by signal"

        case .unknown:
            "exit unknown"
        }
    }

    /// Creates a job from the fields read out of its plist.
    public init(
        label: String,
        plistURL: URL,
        schedule: String,
        state: JobState,
        scheduleExplanation: [String] = [],
        serviceDescription: String? = nil,
        command: String? = nil,
        outLog: String? = nil,
        errorLog: String? = nil
    ) {
        self.label = label
        self.plistURL = plistURL
        self.schedule = schedule
        self.state = state
        self.scheduleExplanation = scheduleExplanation
        self.serviceDescription = serviceDescription
        self.command = command
        self.outLog = outLog
        self.errorLog = errorLog
    }
}
