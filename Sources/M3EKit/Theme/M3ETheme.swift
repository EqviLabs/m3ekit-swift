import SwiftUI

// MARK: - Color

extension Color {
  /// Creates a color from a 0xRRGGBB integer.
  public init(m3eHex hex: UInt32, alpha: Double = 1) {
    self.init(
      .sRGB,
      red: Double((hex >> 16) & 0xFF) / 255,
      green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255,
      opacity: alpha
    )
  }

  /// Parses `#RGB`, `#RRGGBB` or `#RRGGBBAA`.
  public init?(m3eString s: String) {
    var str = s.trimmingCharacters(in: .whitespaces)
    guard str.hasPrefix("#") else { return nil }
    str.removeFirst()
    if str.count == 3 { str = str.map { "\($0)\($0)" }.joined() }
    guard let v = UInt64(str, radix: 16) else { return nil }
    if str.count == 8 {
      self.init(m3eHex: UInt32(v >> 8), alpha: Double(v & 0xFF) / 255)
    } else if str.count == 6 {
      self.init(m3eHex: UInt32(v))
    } else {
      return nil
    }
  }
}

/// All 49 M3 color roles. Read with `colors.primary`, `colors[.onSurface]`.
public struct M3EColorScheme: Equatable {
  private var values: [String: Color]

  /// Baseline scheme with the given roles replaced. Roles you leave out keep their baseline value.
  public init(dark: Bool = false, _ roles: [M3EColorRole: Color] = [:]) {
    values = (dark ? BaselineColors.dark : BaselineColors.light).mapValues { Color(m3eHex: $0) }
    for (k, v) in roles { values[k.rawValue] = v }
  }

  /// Baseline scheme with roles replaced from hex strings (`"primary": "#6750A4"`), e.g. one
  /// scheme from a Material Theme Builder export. Unknown keys and invalid colors are ignored.
  public init(dark: Bool = false, hex: [String: String]) {
    self.init(dark: dark)
    for (k, v) in hex {
      if let role = M3EColorRole(rawValue: k), let c = Color(m3eString: v) { values[role.rawValue] = c }
    }
  }

  public subscript(role: M3EColorRole) -> Color {
    get { values[role.rawValue] ?? .pink }
    set { values[role.rawValue] = newValue }
  }

  /// Resolves a role by name (`"tertiaryContainer"`). Nil when the name is not a role.
  public subscript(name name: String) -> Color? { values[name] }

  public static let baselineLight = M3EColorScheme(dark: false)
  public static let baselineDark = M3EColorScheme(dark: true)
}

// MARK: - Typography

public struct M3ETextStyle: Equatable {
  public var fontFamily: String?
  public var fontSize: CGFloat
  public var lineHeight: CGFloat
  public var letterSpacing: CGFloat
  public var fontWeight: Font.Weight

  public init(fontFamily: String? = nil, fontSize: CGFloat, lineHeight: CGFloat, letterSpacing: CGFloat = 0,
              fontWeight: Font.Weight = .regular) {
    self.fontFamily = fontFamily
    self.fontSize = fontSize
    self.lineHeight = lineHeight
    self.letterSpacing = letterSpacing
    self.fontWeight = fontWeight
  }

  public var font: Font {
    if let family = fontFamily, !family.isEmpty {
      return Font.custom(family, size: fontSize).weight(fontWeight)
    }
    return Font.system(size: fontSize, weight: fontWeight)
  }

  /// Extra spacing between lines so the effective line height matches the token.
  public var lineSpacing: CGFloat {
    max(0, lineHeight - fontSize * 1.2)
  }

  /// "100"..."900" / "bold" → Font.Weight.
  public static func weight(_ s: String) -> Font.Weight {
    switch s {
    case "100": return .ultraLight
    case "200": return .thin
    case "300": return .light
    case "500": return .medium
    case "600": return .semibold
    case "700", "bold": return .bold
    case "800": return .heavy
    case "900": return .black
    default: return .regular
    }
  }
}

/// The 15 M3 type roles. Each has an emphasized variant (`typography[.titleMedium, emphasized: true]`).
public enum M3ETypeRole: String, CaseIterable, Sendable {
  case displayLarge, displayMedium, displaySmall
  case headlineLarge, headlineMedium, headlineSmall
  case titleLarge, titleMedium, titleSmall
  case bodyLarge, bodyMedium, bodySmall
  case labelLarge, labelMedium, labelSmall
}

public struct M3ETypography: Equatable {
  var styles: [String: M3ETextStyle]

  public subscript(role: M3ETypeRole, emphasized emphasized: Bool = false) -> M3ETextStyle {
    get { self[role.rawValue + (emphasized ? "Emphasized" : "")] }
    set { styles[role.rawValue + (emphasized ? "Emphasized" : "")] = newValue }
  }

  subscript(_ role: String) -> M3ETextStyle {
    styles[role] ?? M3ETypography.baseline.styles[role] ?? M3ETextStyle(fontSize: 14, lineHeight: 20, letterSpacing: 0.1, fontWeight: .medium)
  }

  /// Baseline scale, optionally with brand / plain font families (like Compose's `Typography` + font family).
  /// Display, headline and title use `brandFontFamily`; body and label use `plainFontFamily`.
  public static func baseline(brandFontFamily: String? = nil, plainFontFamily: String? = nil) -> M3ETypography {
    var t = baseline
    for role in M3ETypeRole.allCases {
      let brand = role.rawValue.hasPrefix("display") || role.rawValue.hasPrefix("headline") || role.rawValue.hasPrefix("title")
      let family = brand ? brandFontFamily : plainFontFamily
      guard let family else { continue }
      t[role].fontFamily = family
      t[role, emphasized: true].fontFamily = family
    }
    return t
  }

  public static let baseline: M3ETypography = {
    // [size, lineHeight, tracking, weight, emphasizedWeight]
    let scale: [String: (CGFloat, CGFloat, CGFloat, Font.Weight, Font.Weight)] = [
      "displayLarge": (57, 64, -0.25, .regular, .medium),
      "displayMedium": (45, 52, 0, .regular, .medium),
      "displaySmall": (36, 44, 0, .regular, .medium),
      "headlineLarge": (32, 40, 0, .regular, .medium),
      "headlineMedium": (28, 36, 0, .regular, .medium),
      "headlineSmall": (24, 32, 0, .regular, .medium),
      "titleLarge": (22, 28, 0, .regular, .medium),
      "titleMedium": (16, 24, 0.15, .medium, .bold),
      "titleSmall": (14, 20, 0.1, .medium, .bold),
      "bodyLarge": (16, 24, 0.5, .regular, .medium),
      "bodyMedium": (14, 20, 0.25, .regular, .medium),
      "bodySmall": (12, 16, 0.4, .regular, .medium),
      "labelLarge": (14, 20, 0.1, .medium, .bold),
      "labelMedium": (12, 16, 0.5, .medium, .bold),
      "labelSmall": (11, 16, 0.5, .medium, .bold),
    ]
    var styles: [String: M3ETextStyle] = [:]
    for (k, v) in scale {
      styles[k] = M3ETextStyle(fontSize: v.0, lineHeight: v.1, letterSpacing: v.2, fontWeight: v.3)
      styles[k + "Emphasized"] = M3ETextStyle(fontSize: v.0, lineHeight: v.1, letterSpacing: v.2, fontWeight: v.4)
    }
    return M3ETypography(styles: styles)
  }()
}

// MARK: - Shapes

/// M3 corner radius scale (points).
public struct M3EShapeScale: Equatable {
  public var none: CGFloat = 0
  public var extraSmall: CGFloat = 4
  public var small: CGFloat = 8
  public var medium: CGFloat = 12
  public var large: CGFloat = 16
  public var largeIncreased: CGFloat = 20
  public var extraLarge: CGFloat = 28
  public var extraLargeIncreased: CGFloat = 32
  public var extraExtraLarge: CGFloat = 48
  public var full: CGFloat = 9999

  public init() {}

  subscript(_ name: String) -> CGFloat? {
    switch name {
    case "none": return none
    case "extraSmall": return extraSmall
    case "small": return small
    case "medium": return medium
    case "large": return large
    case "largeIncreased": return largeIncreased
    case "extraLarge": return extraLarge
    case "extraLargeIncreased": return extraLargeIncreased
    case "extraExtraLarge": return extraExtraLarge
    case "full": return full
    default: return nil
    }
  }

  fileprivate mutating func set(_ name: String, _ v: CGFloat) {
    switch name {
    case "none": none = v
    case "extraSmall": extraSmall = v
    case "small": small = v
    case "medium": medium = v
    case "large": large = v
    case "largeIncreased": largeIncreased = v
    case "extraLarge": extraLarge = v
    case "extraLargeIncreased": extraLargeIncreased = v
    case "extraExtraLarge": extraExtraLarge = v
    case "full": full = v
    default: break
    }
  }
}

// MARK: - Motion

/// A physics spring matching Compose `spring(dampingRatio, stiffness)` (mass = 1).
public struct M3ESpring: Equatable {
  public var dampingRatio: Double
  public var stiffness: Double

  public init(dampingRatio: Double, stiffness: Double) {
    self.dampingRatio = dampingRatio
    self.stiffness = stiffness
  }

  public var animation: Animation {
    .interpolatingSpring(mass: 1, stiffness: stiffness, damping: 2 * dampingRatio * stiffness.squareRoot())
  }
}

/// M3 motion scheme. Spatial springs move things and may overshoot; effects springs animate color/opacity.
public struct M3EMotionScheme: Equatable {
  public var defaultSpatial: M3ESpring
  public var fastSpatial: M3ESpring
  public var slowSpatial: M3ESpring
  public var defaultEffects: M3ESpring
  public var fastEffects: M3ESpring
  public var slowEffects: M3ESpring

  public init(defaultSpatial: M3ESpring, fastSpatial: M3ESpring, slowSpatial: M3ESpring,
              defaultEffects: M3ESpring, fastEffects: M3ESpring, slowEffects: M3ESpring) {
    self.defaultSpatial = defaultSpatial
    self.fastSpatial = fastSpatial
    self.slowSpatial = slowSpatial
    self.defaultEffects = defaultEffects
    self.fastEffects = fastEffects
    self.slowEffects = slowEffects
  }

  /// `MotionScheme.expressive()`: bouncy, the M3E default.
  public static let expressive = M3EMotionScheme(
    defaultSpatial: .init(dampingRatio: 0.8, stiffness: 380),
    fastSpatial: .init(dampingRatio: 0.6, stiffness: 800),
    slowSpatial: .init(dampingRatio: 0.8, stiffness: 200),
    defaultEffects: .init(dampingRatio: 1, stiffness: 1600),
    fastEffects: .init(dampingRatio: 1, stiffness: 3800),
    slowEffects: .init(dampingRatio: 1, stiffness: 800)
  )

  /// `MotionScheme.standard()`: calmer, for utilitarian apps.
  public static let standard = M3EMotionScheme(
    defaultSpatial: .init(dampingRatio: 0.9, stiffness: 700),
    fastSpatial: .init(dampingRatio: 0.9, stiffness: 1400),
    slowSpatial: .init(dampingRatio: 0.9, stiffness: 300),
    defaultEffects: .init(dampingRatio: 1, stiffness: 1600),
    fastEffects: .init(dampingRatio: 1, stiffness: 3800),
    slowEffects: .init(dampingRatio: 1, stiffness: 800)
  )
}

// MARK: - Theme

public struct M3ETheme: Equatable {
  public var dark: Bool
  public var colors: M3EColorScheme
  public var typography: M3ETypography
  public var shapes: M3EShapeScale
  public var motion: M3EMotionScheme

  public init(dark: Bool = false, colors: M3EColorScheme? = nil, typography: M3ETypography = .baseline,
              shapes: M3EShapeScale = M3EShapeScale(), motion: M3EMotionScheme = .expressive) {
    self.dark = dark
    self.colors = colors ?? M3EColorScheme(dark: dark)
    self.typography = typography
    self.shapes = shapes
    self.motion = motion
  }

  public static let baselineLight = M3ETheme(dark: false)
  public static let baselineDark = M3ETheme(dark: true)

  /// Parses the theme JSON produced by `createTheme()` in the React Native package, so one theme
  /// definition can be shared between an RN app and a native one.
  public static func from(json raw: [String: Any]) -> M3ETheme {
    let dark = raw["dark"] as? Bool ?? false
    var theme = M3ETheme(dark: dark)
    if let colors = raw["colors"] as? [String: Any] {
      theme.colors = M3EColorScheme(dark: dark, hex: colors.compactMapValues { $0 as? String })
    }
    if let type = raw["typography"] as? [String: Any] {
      for (k, v) in type {
        guard let d = v as? [String: Any] else { continue }
        let base = theme.typography[k]
        theme.typography.styles[k] = M3ETextStyle(
          fontFamily: d["fontFamily"] as? String,
          fontSize: (d["fontSize"] as? NSNumber).map { CGFloat(truncating: $0) } ?? base.fontSize,
          lineHeight: (d["lineHeight"] as? NSNumber).map { CGFloat(truncating: $0) } ?? base.lineHeight,
          letterSpacing: (d["letterSpacing"] as? NSNumber).map { CGFloat(truncating: $0) } ?? base.letterSpacing,
          fontWeight: (d["fontWeight"] as? String).map(M3ETextStyle.weight) ?? base.fontWeight
        )
      }
    }
    if let shapes = raw["shapes"] as? [String: Any] {
      for (k, v) in shapes { if let n = v as? NSNumber { theme.shapes.set(k, CGFloat(truncating: n)) } }
    }
    if let motion = raw["motion"] as? [String: Any] {
      func spring(_ key: String, _ fallback: M3ESpring) -> M3ESpring {
        guard let d = motion[key] as? [String: Any] else { return fallback }
        return M3ESpring(
          dampingRatio: (d["dampingRatio"] as? NSNumber)?.doubleValue ?? fallback.dampingRatio,
          stiffness: (d["stiffness"] as? NSNumber)?.doubleValue ?? fallback.stiffness
        )
      }
      var m = theme.motion
      m.defaultSpatial = spring("defaultSpatial", m.defaultSpatial)
      m.fastSpatial = spring("fastSpatial", m.fastSpatial)
      m.slowSpatial = spring("slowSpatial", m.slowSpatial)
      m.defaultEffects = spring("defaultEffects", m.defaultEffects)
      m.fastEffects = spring("fastEffects", m.fastEffects)
      m.slowEffects = spring("slowEffects", m.slowEffects)
      theme.motion = m
    }
    return theme
  }

  /// Reads a Material Theme Builder export (`{"schemes": {"light": {...}, "dark": {...}}}`).
  public static func fromThemeBuilder(_ data: Data, dark: Bool) throws -> M3ETheme {
    let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
    let schemes = json["schemes"] as? [String: Any] ?? [:]
    let scheme = schemes[dark ? "dark" : "light"] as? [String: String] ?? [:]
    return M3ETheme(dark: dark, colors: M3EColorScheme(dark: dark, hex: scheme))
  }
}

// MARK: - Environment

private struct M3ELightThemeKey: EnvironmentKey { static let defaultValue: M3ETheme? = nil }
private struct M3EDarkThemeKey: EnvironmentKey { static let defaultValue: M3ETheme? = nil }

extension EnvironmentValues {
  /// The active M3E theme. Without `.m3eTheme(...)` it is the M3 baseline following system light/dark.
  public var m3eTheme: M3ETheme {
    get {
      let dark = colorScheme == .dark
      let custom = dark ? self[M3EDarkThemeKey.self] : self[M3ELightThemeKey.self]
      return custom ?? (dark ? .baselineDark : .baselineLight)
    }
    set {
      self[M3ELightThemeKey.self] = newValue
      self[M3EDarkThemeKey.self] = newValue
    }
  }
}

extension View {
  /// Applies one theme to this subtree, whatever the system appearance.
  public func m3eTheme(_ theme: M3ETheme) -> some View {
    environment(\.m3eTheme, theme)
  }

  /// Applies a light and a dark theme; the subtree follows the system appearance.
  public func m3eTheme(light: M3ETheme, dark: M3ETheme) -> some View {
    environment(\.m3eLightTheme, light).environment(\.m3eDarkTheme, dark)
  }

  /// Sets font, tracking and line spacing from an M3 type role of the active theme.
  public func m3eTextStyle(_ role: M3ETypeRole, emphasized: Bool = false) -> some View {
    modifier(M3ETextStyleModifier(role: role, emphasized: emphasized))
  }
}

extension EnvironmentValues {
  fileprivate var m3eLightTheme: M3ETheme? {
    get { self[M3ELightThemeKey.self] }
    set { self[M3ELightThemeKey.self] = newValue }
  }

  fileprivate var m3eDarkTheme: M3ETheme? {
    get { self[M3EDarkThemeKey.self] }
    set { self[M3EDarkThemeKey.self] = newValue }
  }
}

private struct M3ETextStyleModifier: ViewModifier {
  @Environment(\.m3eTheme) private var theme
  let role: M3ETypeRole
  let emphasized: Bool

  func body(content: Content) -> some View {
    let s = theme.typography[role, emphasized: emphasized]
    content.m3eFont(s).lineSpacing(s.lineSpacing)
  }
}
