/// How a job's last run ended, as `launchctl print` reports it.
public enum LastExit: Equatable, Sendable {
    /// Exited with this status code.
    case code(Int)
    /// Loaded but has not run since.
    case neverRan
    /// Killed by a signal.
    case signal
    /// The output had no readable exit code.
    case unknown
}
