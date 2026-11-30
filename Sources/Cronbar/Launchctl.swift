import Foundation

internal enum Launchctl {
    internal struct Result {
        internal var status: Int32
        internal var output: String
    }

    /// Runs `/bin/launchctl` and returns its exit status with stdout and stderr combined.
    internal static func run(_ arguments: [String]) -> Result {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do {
            try process.run()
        } catch {
            return Result(status: -1, output: error.localizedDescription)
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return Result(status: process.terminationStatus, output: String(bytes: data, encoding: .utf8) ?? "")
    }
}
