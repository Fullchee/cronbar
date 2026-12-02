public import Foundation

/// Turns on Open at Login the first time Cronbar runs; after that, the menu toggle decides.
public enum OpenAtLoginDefault {
    /// Set once registration succeeds, so a user who turns the toggle off stays off.
    public static let appliedKey = "openAtLoginDefaultApplied"

    /// Calls `register` unless an earlier launch already did; a failed `register` retries next launch.
    public static func apply(defaults: UserDefaults, register: () throws -> Void) rethrows {
        guard !defaults.bool(forKey: appliedKey) else {
            return
        }
        try register()
        defaults.set(true, forKey: appliedKey)
    }
}
