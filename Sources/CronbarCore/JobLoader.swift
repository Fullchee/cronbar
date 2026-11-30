public import Foundation

/// Reads every plist in a LaunchAgents folder and asks launchctl for each job's state.
public struct JobLoader: Sendable {
    /// The launchd domain for the logged-in user's agents.
    public static let userDomain = "gui/\(getuid())"

    /// The folder of plists to read.
    public var agentsDirectory: URL
    /// Only jobs whose label starts with this are listed.
    public var labelPrefix: String
    /// Returns `launchctl print` output for a label.
    public var printJob: @Sendable (String) -> String

    /// Creates a loader that lists jobs in `agentsDirectory` whose label starts with `labelPrefix`.
    @preconcurrency
    public init(agentsDirectory: URL, labelPrefix: String, printJob: @escaping @Sendable (String) -> String) {
        self.agentsDirectory = agentsDirectory
        self.labelPrefix = labelPrefix
        self.printJob = printJob
    }

    /// launchd runs `Program` when set, else the first of `ProgramArguments`.
    public static func command(in plist: [String: Any]) -> String? {
        let arguments = plist["ProgramArguments"] as? [String] ?? []
        guard let program = plist["Program"] as? String ?? arguments.first, !program.isEmpty else {
            return nil
        }
        return ([program] + arguments.dropFirst()).map(shellQuoted).joined(separator: " ")
    }

    /// A menu item shows one line and grows as wide as its title, so long text must be cut.
    public static func menuLine(_ text: String, limit: Int = 80) -> String {
        let line = text.split(whereSeparator: \.isNewline).joined(separator: " ⏎ ")
        return line.count > limit ? String(line.prefix(limit - 1)) + "…" : line
    }

    private static func shellQuoted(_ argument: String) -> String {
        guard argument.isEmpty || argument.contains(where: { $0.isWhitespace || $0 == "'" || $0 == "\"" }) else {
            return argument
        }
        return "'" + argument.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// Jobs in `agentsDirectory`, sorted by file name, whose label starts with `labelPrefix`.
    public func load() -> [Job] {
        let urls =
            (try? FileManager.default.contentsOfDirectory(at: agentsDirectory, includingPropertiesForKeys: nil))
            ?? []
        return
            urls
            .filter { $0.pathExtension == "plist" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap(job)
    }

    private func job(at url: URL) -> Job? {
        guard let data = try? Data(contentsOf: url),
            // the format out-parameter is an optional raw pointer, so the call is unsafe even when passing nil
            let plist = unsafe try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let label = plist["Label"] as? String,
            label.hasPrefix(labelPrefix)
        else {
            return nil
        }
        return Job(
            label: label,
            plistURL: url,
            schedule: Schedule.words(for: plist),
            state: JobState.parse(launchctlPrint: printJob(label)),
            serviceDescription: (plist["ServiceDescription"] as? String).flatMap { $0.isEmpty ? nil : $0 },
            command: Self.command(in: plist),
            outLog: plist["StandardOutPath"] as? String,
            errorLog: plist["StandardErrorPath"] as? String
        )
    }
}
