import Foundation

/// Load state and last exit of a job, read from `launchctl print gui/<uid>/<label>`.
public struct JobState: Equatable, Sendable {
    /// Whether launchd has the job loaded in this login session.
    public var isLoaded: Bool
    /// How the last run ended.
    public var lastExit: LastExit

    /// A loaded job whose last run exited non-zero or was killed.
    public var isFailure: Bool {
        guard isLoaded else {
            return false
        }
        switch lastExit {
        case .code(let code):
            return code != 0

        case .signal:
            return true

        case .neverRan, .unknown:
            return false
        }
    }

    /// Creates a state from its two fields.
    public init(isLoaded: Bool, lastExit: LastExit) {
        self.isLoaded = isLoaded
        self.lastExit = lastExit
    }

    /// The `launchctl print` format is undocumented, so only the first match of each field counts.
    public static func parse(launchctlPrint output: String) -> Self {
        let lines = output.split(separator: "\n", omittingEmptySubsequences: false)
        // The service block opens on an unindented "gui/501/label = {" line.
        let hasServiceBlock = lines.contains { line in
            guard let first = line.first, !first.isWhitespace else {
                return false
            }
            return line.contains(" = {")
        }
        let fields = lines.map { $0.trimmingCharacters(in: .whitespaces) }

        if let exitLine = fields.first(where: { $0.hasPrefix("last exit code = ") }) {
            let value = exitLine.dropFirst("last exit code = ".count)
            if value.contains("never exited") {
                return Self(isLoaded: hasServiceBlock, lastExit: .neverRan)
            }
            let number = value.prefix { $0 == "-" || $0.isNumber }
            return Self(isLoaded: hasServiceBlock, lastExit: Int(number).map(LastExit.code) ?? .unknown)
        }
        guard hasServiceBlock else {
            return Self(isLoaded: false, lastExit: .unknown)
        }
        if fields.contains(where: { $0.hasPrefix("last terminating signal = ") }) {
            return Self(isLoaded: true, lastExit: .signal)
        }
        return Self(isLoaded: true, lastExit: .neverRan)
    }
}
