import Foundation

/// A menu action that runs `launchctl` on one job.
public enum JobAction: Sendable {
    /// Starts the job now, whatever its schedule.
    case runNow
    /// Unloads the job.
    case turnOff
    /// Loads the job.
    case turnOn

    /// Turning on or off loads or unloads for this login session only; the plist stays as is.
    public func launchctlArguments(for job: Job, domain: String) -> [String] {
        switch self {
        case .runNow:
            ["kickstart", "\(domain)/\(job.label)"]

        case .turnOff:
            ["bootout", domain, job.plistURL.path]

        case .turnOn:
            ["bootstrap", domain, job.plistURL.path]
        }
    }
}
