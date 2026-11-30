// swift-tools-version:6.2
import PackageDescription

let strictSettings: [SwiftSetting] = [
    .treatAllWarnings(as: .error),
    .strictMemorySafety(),
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("InternalImportsByDefault"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
    .enableUpcomingFeature("ImmutableWeakCaptures"),
]

let package = Package(
    name: "Cronbar",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CronbarCore", swiftSettings: strictSettings),
        .executableTarget(name: "Cronbar", dependencies: ["CronbarCore"], swiftSettings: strictSettings),
        .testTarget(
            name: "CronbarCoreTests",
            dependencies: ["CronbarCore"],
            resources: [.copy("Fixtures")],
            swiftSettings: strictSettings
        ),
    ]
)
