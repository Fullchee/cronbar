/// The colour of a job's dot in the menu.
public enum JobStatus: String, Sendable {
    /// Loaded, and the last run failed.
    case failing
    /// Not loaded.
    case off
    /// Loaded, and the last run did not fail.
    case on

    /// The SF Symbol drawn for this status.
    public var systemImage: String {
        self == .failing ? "exclamationmark.circle.fill" : "circle.fill"
    }
}
