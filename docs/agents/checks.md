# Checks

Run all three before each push. CI runs the same ones on `main`, after the push.

1. `swift format lint --strict --recursive --parallel Sources Tests Package.swift`: format.
2. `swiftlint lint --strict`: lint.
3. `swift test`: build and tests. A warning fails the build.

When you change a file in `.github/workflows/`, also run `zizmor --offline .github`.
