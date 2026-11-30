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
        // launchctl can print non-UTF-8 paths; lossy decoding keeps the rest of the output parseable
        // swiftlint:disable:next optional_data_string_conversion
        return Result(status: process.terminationStatus, output: String(decoding: data, as: UTF8.self))
    }
}
