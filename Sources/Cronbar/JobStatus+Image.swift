import AppKit
import CronbarCore

extension JobStatus {
    /// Palette symbols take one colour per layer.
    ///
    /// With one colour, the exclamation mark is drawn the same orange as its circle.
    internal var paletteColours: [NSColor] {
        switch self {
        case .failing:
            [.white, .systemOrange]

        case .off:
            [.systemRed]

        case .on:
            [.systemGreen]
        }
    }

    /// Menus tint template images monochrome, so the dot must be a non-template image to keep its colour.
    internal var colouredImage: NSImage {
        guard let symbol = NSImage(systemSymbolName: systemImage, accessibilityDescription: rawValue),
            let image = symbol.withSymbolConfiguration(.init(paletteColors: paletteColours))
        else {
            preconditionFailure("macOS 14 ships the \(systemImage) symbol")
        }
        image.isTemplate = false
        return image
    }
}
