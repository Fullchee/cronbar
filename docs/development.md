# Develop Cronbar

- **Setup**: `brew install swiftlint lefthook`, then `lefthook install` and `mise install`. `swift format` ships with Xcode.
- **Tests**: `swift test`. Warnings fail the build.
- **Format**: `swift format -i -r Sources Tests Package.swift`
- **Lint**: `swiftlint lint --strict` and `swift format lint --strict -r Sources Tests Package.swift`. Pre-commit runs both on staged files.
- **Run**: `swift run Cronbar`
- **Build the app**: `scripts/build-app.sh 1.2.3` writes `dist/Cronbar.app` and `dist/Cronbar.zip`.
- **Icon**: `scripts/make-icon.swift` draws `assets/icon.png`. The build script turns it into the app icon.
- **Release**: push a `v*` tag. GitHub Actions tests, builds and publishes the zip.

`CronbarCore` holds the parsing and is fully tested. The `Cronbar` target is the SwiftUI menu.

Strictness is on everywhere. See [Swift engineering practices](research/swift-engineering-practices.md) for why.

- **Compiler**: Swift 6 language mode, warnings as errors, strict memory safety and the upcoming features listed in `Package.swift`.
- **SwiftLint**: every lint rule (not the analyzer rules). `.swiftlint.yml` turns off only rules that contradict another rule.
- **swift-format**: every rule, in `.swift-format`.
