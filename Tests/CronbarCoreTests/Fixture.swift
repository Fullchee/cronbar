import Foundation
import Testing

internal enum Fixture {
    internal static func directory() throws -> URL {
        try #require(Bundle.module.url(forResource: "Fixtures", withExtension: nil))
    }

    internal static func plistDirectory() throws -> URL {
        try directory().appending(path: "plists")
    }

    internal static func plist(_ name: String) throws -> [String: Any] {
        let data = try Data(contentsOf: plistDirectory().appending(path: "\(name).plist"))
        return try #require(unsafe PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    }

    internal static func launchctlPrint(_ name: String) throws -> String {
        try String(contentsOf: directory().appending(path: "launchctl/\(name).txt"), encoding: .utf8)
    }
}
