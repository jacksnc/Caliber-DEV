#if canImport(SwiftUI)
import SwiftUI

extension RGBA {
    public var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

/// The palette in force plus the accessibility settings that change how glass is drawn.
public struct HeliosTheme: Equatable {
    /// Opaque, higher contrast controls over Caliber's true black canvas.
    public static let oled = HeliosTheme(palette: .darkHighContrast, reduceTransparency: true)

    public var palette: HeliosPalette
    /// Reduce Transparency: draw opaque surfaces instead of blurred glass.
    public var reduceTransparency: Bool

    public init(palette: HeliosPalette, reduceTransparency: Bool = false) {
        self.palette = palette
        self.reduceTransparency = reduceTransparency
    }
}

private struct HeliosThemeKey: EnvironmentKey {
    static let defaultValue = HeliosTheme(palette: .dark)
}

extension EnvironmentValues {
    public var heliosTheme: HeliosTheme {
        get { self[HeliosThemeKey.self] }
        set { self[HeliosThemeKey.self] = newValue }
    }
}

private struct HeliosThemeResolver: ViewModifier {
    let forcedTheme: HeliosTheme?
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content.environment(
            \.heliosTheme,
            forcedTheme ?? HeliosTheme(
                palette: .palette(dark: colorScheme == .dark, increasedContrast: contrast == .increased),
                reduceTransparency: reduceTransparency
            )
        )
    }
}

extension View {
    /// Resolves the Helios palette from the colour scheme, Increase Contrast and Reduce Transparency, and hands it to
    /// every descendant. Apply once at the root, below any `.preferredColorScheme`.
    public func heliosThemed(forcedTheme: HeliosTheme? = nil) -> some View {
        modifier(HeliosThemeResolver(forcedTheme: forcedTheme))
    }
}

/// The appearance choice in Settings. `system` follows the device.
public enum ThemePreference: String, CaseIterable, Identifiable, Sendable {
    case system, dark, light

    public var id: String { rawValue }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}
#endif
