import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Environment switches

private struct M3EFontScalingKey: EnvironmentKey { static let defaultValue = true }
private struct M3EAnimationPausedKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
  /// Whether M3E text scales with the user's text size setting (Dynamic Type). Default true.
  public var m3eFontScaling: Bool {
    get { self[M3EFontScalingKey.self] }
    set { self[M3EFontScalingKey.self] = newValue }
  }

  /// Pauses continuous M3E animations (loaders, wavy progress, spinning shapes), e.g. while a
  /// container knows its content is off-screen.
  public var m3eAnimationPaused: Bool {
    get { self[M3EAnimationPausedKey.self] }
    set { self[M3EAnimationPausedKey.self] = newValue }
  }
}

extension View {
  /// Turns Dynamic Type scaling of M3E text on or off for this subtree.
  public func m3eFontScaling(_ enabled: Bool) -> some View {
    environment(\.m3eFontScaling, enabled)
  }
}

// MARK: - Scaled fonts

extension M3ETextStyle {
  /// The font at a size scaled for the given Dynamic Type size (relative to the body style).
  func font(scaledFor size: DynamicTypeSize?) -> Font {
    var copy = self
    copy.fontSize = M3EFontScale.scaled(fontSize, for: size)
    return copy.font
  }
}

enum M3EFontScale {
  static func scaled(_ value: CGFloat, for size: DynamicTypeSize?) -> CGFloat {
    #if canImport(UIKit) && !os(watchOS)
    guard let size else { return value }
    let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
    return UIFontMetrics(forTextStyle: .body).scaledValue(for: value, compatibleWith: traits)
    #else
    return value
    #endif
  }
}

#if canImport(UIKit) && !os(watchOS)
extension UIContentSizeCategory {
  init(_ size: DynamicTypeSize) {
    switch size {
    case .xSmall: self = .extraSmall
    case .small: self = .small
    case .medium: self = .medium
    case .large: self = .large
    case .xLarge: self = .extraLarge
    case .xxLarge: self = .extraExtraLarge
    case .xxxLarge: self = .extraExtraExtraLarge
    case .accessibility1: self = .accessibilityMedium
    case .accessibility2: self = .accessibilityLarge
    case .accessibility3: self = .accessibilityExtraLarge
    case .accessibility4: self = .accessibilityExtraExtraLarge
    case .accessibility5: self = .accessibilityExtraExtraExtraLarge
    @unknown default: self = .large
    }
  }
}
#endif

private struct M3EFontModifier: ViewModifier {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.m3eFontScaling) private var scaling
  let style: M3ETextStyle

  func body(content: Content) -> some View {
    content
      .font(style.font(scaledFor: scaling ? dynamicTypeSize : nil))
      .tracking(style.letterSpacing)
  }
}

extension View {
  /// Applies an M3 text style: font, weight, tracking, scaled with Dynamic Type.
  func m3eFont(_ style: M3ETextStyle) -> some View {
    modifier(M3EFontModifier(style: style))
  }
}
