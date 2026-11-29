// Public seed-color API on top of the Material Color Utilities port.
import SwiftUI

/// Dynamic color scheme variants (Material Color Utilities). M3 Expressive apps typically use
/// `.expressive` or `.vibrant`.
public enum M3ESchemeVariant: String, CaseIterable, Sendable {
  case tonalSpot, expressive, vibrant, fidelity, content, neutral, monochrome, rainbow, fruitSalad

  var mcu: MCUVariant {
    switch self {
    case .tonalSpot: return .tonalSpot
    case .expressive: return .expressive
    case .vibrant: return .vibrant
    case .fidelity: return .fidelity
    case .content: return .content
    case .neutral: return .neutral
    case .monochrome: return .monochrome
    case .rainbow: return .rainbow
    case .fruitSalad: return .fruitSalad
    }
  }
}

extension M3EColorScheme {
  /// A full 49-role scheme generated from one seed color, identical to `createTheme({ seedColor })`
  /// in the React Native package (2025 color spec).
  ///
  ///     M3EColorScheme(seed: 0x006A6A, dark: false, variant: .expressive)
  ///
  /// - contrast: -1 (reduced) … 0 (standard) … 1 (high).
  public init(seed: UInt32, dark: Bool = false, variant: M3ESchemeVariant = .tonalSpot, contrast: Double = 0) {
    self.init(dark: dark, Self.seedRoles(argb: Int(seed | 0xFF00_0000), dark: dark, variant: variant, contrast: contrast))
  }

  /// Seed from a hex string (`"#006A6A"`). Invalid strings give the baseline scheme.
  public init(seedHex: String, dark: Bool = false, variant: M3ESchemeVariant = .tonalSpot, contrast: Double = 0) {
    var s = seedHex.trimmingCharacters(in: .whitespaces)
    if s.hasPrefix("#") { s.removeFirst() }
    if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
    guard s.count == 6, let v = UInt32(s, radix: 16) else {
      self.init(dark: dark)
      return
    }
    self.init(seed: v, dark: dark, variant: variant, contrast: contrast)
  }

  /// ARGB values for each role, for exporting or testing.
  static func seedArgb(argb: Int, dark: Bool, variant: M3ESchemeVariant, contrast: Double) -> [M3EColorRole: Int] {
    let scheme = DynamicScheme(sourceColorHct: Hct(argb: argb), variant: variant.mcu,
                               contrastLevel: MathUtils.clampDouble(-1, 1, contrast), isDark: dark,
                               platform: .phone, specVersion: .v2025)
    let spec = ColorSpec2025()
    var out: [M3EColorRole: Int] = [:]
    for role in M3EColorRole.allCases {
      if role == .shadow {
        out[role] = 0xFF00_0000
        continue
      }
      out[role] = dynamicColor(role, spec).getArgb(scheme)
    }
    return out
  }

  private static func seedRoles(argb: Int, dark: Bool, variant: M3ESchemeVariant, contrast: Double) -> [M3EColorRole: Color] {
    seedArgb(argb: argb, dark: dark, variant: variant, contrast: contrast)
      .mapValues { Color(m3eHex: UInt32(truncatingIfNeeded: $0 & 0xFFFFFF)) }
  }

  private static func dynamicColor(_ role: M3EColorRole, _ c: ColorSpec2025) -> DynamicColor {
    switch role {
    case .background: return c.background()
    case .onBackground: return c.onBackground()
    case .surface: return c.surface()
    case .surfaceDim: return c.surfaceDim()
    case .surfaceBright: return c.surfaceBright()
    case .surfaceContainerLowest: return c.surfaceContainerLowest()
    case .surfaceContainerLow: return c.surfaceContainerLow()
    case .surfaceContainer: return c.surfaceContainer()
    case .surfaceContainerHigh: return c.surfaceContainerHigh()
    case .surfaceContainerHighest: return c.surfaceContainerHighest()
    case .onSurface: return c.onSurface()
    case .surfaceVariant: return c.surfaceVariant()
    case .onSurfaceVariant: return c.onSurfaceVariant()
    case .inverseSurface: return c.inverseSurface()
    case .inverseOnSurface: return c.inverseOnSurface()
    case .outline: return c.outline()
    case .outlineVariant: return c.outlineVariant()
    case .shadow: return c.shadow()
    case .scrim: return c.scrim()
    case .surfaceTint: return c.surfaceTint()
    case .primary: return c.primary()
    case .onPrimary: return c.onPrimary()
    case .primaryContainer: return c.primaryContainer()
    case .onPrimaryContainer: return c.onPrimaryContainer()
    case .inversePrimary: return c.inversePrimary()
    case .secondary: return c.secondary()
    case .onSecondary: return c.onSecondary()
    case .secondaryContainer: return c.secondaryContainer()
    case .onSecondaryContainer: return c.onSecondaryContainer()
    case .tertiary: return c.tertiary()
    case .onTertiary: return c.onTertiary()
    case .tertiaryContainer: return c.tertiaryContainer()
    case .onTertiaryContainer: return c.onTertiaryContainer()
    case .error: return c.error()
    case .onError: return c.onError()
    case .errorContainer: return c.errorContainer()
    case .onErrorContainer: return c.onErrorContainer()
    case .primaryFixed: return c.primaryFixed()
    case .primaryFixedDim: return c.primaryFixedDim()
    case .onPrimaryFixed: return c.onPrimaryFixed()
    case .onPrimaryFixedVariant: return c.onPrimaryFixedVariant()
    case .secondaryFixed: return c.secondaryFixed()
    case .secondaryFixedDim: return c.secondaryFixedDim()
    case .onSecondaryFixed: return c.onSecondaryFixed()
    case .onSecondaryFixedVariant: return c.onSecondaryFixedVariant()
    case .tertiaryFixed: return c.tertiaryFixed()
    case .tertiaryFixedDim: return c.tertiaryFixedDim()
    case .onTertiaryFixed: return c.onTertiaryFixed()
    case .onTertiaryFixedVariant: return c.onTertiaryFixedVariant()
    }
  }
}

extension M3ETheme {
  /// A theme whose colors are generated from one seed color.
  ///
  ///     ContentView().m3eTheme(light: .init(seed: 0x006A6A), dark: .init(seed: 0x006A6A, dark: true))
  public init(seed: UInt32, dark: Bool = false, variant: M3ESchemeVariant = .tonalSpot, contrast: Double = 0,
              typography: M3ETypography = .baseline, shapes: M3EShapeScale = M3EShapeScale(),
              motion: M3EMotionScheme = .expressive) {
    self.init(dark: dark, colors: M3EColorScheme(seed: seed, dark: dark, variant: variant, contrast: contrast),
              typography: typography, shapes: shapes, motion: motion)
  }
}

extension View {
  /// Seed-color theming in one line: light and dark schemes from `seed`, following system appearance.
  public func m3eTheme(seed: UInt32, variant: M3ESchemeVariant = .tonalSpot, contrast: Double = 0) -> some View {
    m3eTheme(light: M3ETheme(seed: seed, dark: false, variant: variant, contrast: contrast),
             dark: M3ETheme(seed: seed, dark: true, variant: variant, contrast: contrast))
  }
}
