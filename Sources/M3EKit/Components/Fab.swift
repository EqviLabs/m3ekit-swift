// SwiftUI port of M3 Expressive FloatingActionButton / Medium / Large / ExtendedFloatingActionButton.
import SwiftUI

/// FAB sizes. The small FAB is deprecated in M3E.
public enum M3EFabSize: String, CaseIterable, Sendable {
  case baseline, medium, large
}

/// FAB color pairs.
public enum M3EFabColor: String, CaseIterable, Sendable {
  case primaryContainer, secondaryContainer, tertiaryContainer, primary, secondary, tertiary, surface
}

struct M3EFabMetrics {
  var size: CGFloat
  var icon: CGFloat
  var radius: String
  var padding: CGFloat
  var spacing: CGFloat
  var textStyle: String

  func applying(_ o: M3EOverrides) -> M3EFabMetrics {
    var s = self
    if let v = o.height { s.size = v }
    if let v = o.iconSize { s.icon = v }
    if let v = o.paddingHorizontal { s.padding = v }
    if let v = o.iconSpacing { s.spacing = v }
    return s
  }

  static func of(_ s: M3EFabSize) -> M3EFabMetrics {
    switch s {
    case .medium: return .init(size: 80, icon: 28, radius: "largeIncreased", padding: 26, spacing: 16, textStyle: "titleLarge")
    case .large: return .init(size: 96, icon: 32, radius: "extraLarge", padding: 28, spacing: 20, textStyle: "headlineSmall")
    case .baseline: return .init(size: 56, icon: 24, radius: "large", padding: 16, spacing: 8, textStyle: "titleMedium")
    }
  }

  static func colors(_ name: M3EFabColor, _ c: M3EColorScheme) -> (Color, Color) {
    switch name {
    case .secondaryContainer: return (c.secondaryContainer, c.onSecondaryContainer)
    case .tertiaryContainer: return (c.tertiaryContainer, c.onTertiaryContainer)
    case .primary: return (c.primary, c.onPrimary)
    case .secondary: return (c.secondary, c.onSecondary)
    case .tertiary: return (c.tertiary, c.onTertiary)
    case .surface: return (c.surfaceContainerHigh, c.primary)
    case .primaryContainer: return (c.primaryContainer, c.onPrimaryContainer)
    }
  }
}

/// M3 Expressive floating action button.
///
///     M3EFab("edit", size: .large) { compose() }
public struct M3EFab: View {
  let core: M3EFabCore

  public init(_ icon: String, size: M3EFabSize = .baseline, color: M3EFabColor = .primaryContainer,
              lowered: Bool = false, accessibilityLabel: String? = nil, haptics: Bool = true,
              overrides: M3EOverrides = M3EOverrides(), action: @escaping () -> Void) {
    core = M3EFabCore(icon: icon, label: nil, expanded: false, size: size, color: color, lowered: lowered,
                      accessibilityLabel: accessibilityLabel, haptics: haptics, overrides: overrides, action: action)
  }

  public var body: some View { core }
}

/// M3 Expressive extended FAB. Collapses to an icon-only FAB with a spring when `expanded` is false.
///
///     M3EExtendedFab("edit", label: "Compose", expanded: !isScrolling) { compose() }
public struct M3EExtendedFab: View {
  let core: M3EFabCore

  public init(_ icon: String, label: String, expanded: Bool = true, size: M3EFabSize = .baseline,
              color: M3EFabColor = .primaryContainer, lowered: Bool = false, accessibilityLabel: String? = nil,
              haptics: Bool = true, overrides: M3EOverrides = M3EOverrides(), action: @escaping () -> Void) {
    core = M3EFabCore(icon: icon, label: label, expanded: expanded, size: size, color: color, lowered: lowered,
                      accessibilityLabel: accessibilityLabel, haptics: haptics, overrides: overrides, action: action)
  }

  public var body: some View { core }
}

struct M3EFabCore: View {
  let icon: String
  let label: String?
  let expanded: Bool
  let size: M3EFabSize
  let color: M3EFabColor
  let lowered: Bool
  let accessibilityLabel: String?
  let haptics: Bool
  let overrides: M3EOverrides
  let action: () -> Void

  @Environment(\.m3eTheme) private var theme
  @State private var pressed = false
  /// Natural width of the label, so the collapse animates between two real numbers
  /// (SwiftUI cannot interpolate `nil` ↔ 0, which made the container jump).
  @State private var labelWidth: CGFloat = 0

  private var hasLabel: Bool { label?.isEmpty == false }
  private var extended: Bool { hasLabel && expanded }

  @ViewBuilder
  private func fab(extended: Bool, measuring: Bool) -> some View {
    let o = overrides
    let m = M3EFabMetrics.of(size).applying(o)
    let (container, content) = M3EFabMetrics.colors(color, theme.colors)
    let style = o.apply(M3ESurfaceStyle(container: container, content: content, shadow: lowered ? 1 : 6))
    let text = o.apply(theme.typography[m.textStyle])
    let tokenRadius = theme.shapes[m.radius] ?? 16
    let radius = o.radius(rest: tokenRadius, pressed: tokenRadius, checked: nil, isPressed: false, isChecked: false)
    let iconInset = (m.size - m.icon) / 2

    HStack(spacing: 0) {
      M3EIcon(name: icon, size: m.icon)
      if hasLabel, let label {
        Text(label)
          .m3eFont(text)
          .lineLimit(1)
          .padding(.leading, m.spacing)
          .padding(.trailing, m.padding - iconInset)
          .fixedSize()
          .background(GeometryReader { g in
            Color.clear
              .onAppear { if measuring { labelWidth = g.size.width } }
              .m3eOnChange(of: g.size.width) { if measuring { labelWidth = $0 } }
          })
          .frame(width: extended ? (measuring ? nil : labelWidth) : 0, alignment: .leading)
          .opacity(extended ? 1 : 0)
          .clipped()
      }
    }
    .padding(.horizontal, iconInset)
    .frame(minWidth: m.size, minHeight: m.size, maxHeight: m.size, alignment: .leading)
    .m3eSurface(M3ECornerShape(radius), style: style, pressed: pressed, theme: theme)
  }

  var body: some View {
    // Invisible copy at the extended width keeps the label measured even while collapsed.
    fab(extended: extended, measuring: true)
      .hidden()
      .overlay(alignment: .leading) {
        Button {
          if haptics { M3EHaptics.tap() }
          action()
        } label: {
          fab(extended: extended, measuring: false)
            .m3ePressScale(pressed, animation: theme.motion.fastSpatial.animation)
            .animation(theme.motion.defaultSpatial.animation, value: extended)
        }
        .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
        .accessibilityLabel(accessibilityLabel ?? label ?? icon)
      }
      .animation(theme.motion.defaultSpatial.animation, value: extended)
  }
}
