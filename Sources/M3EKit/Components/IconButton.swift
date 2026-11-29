// SwiftUI port of the M3 Expressive IconButton family (IconButton.kt, IconButtonDefaults.kt).
import SwiftUI

public enum M3EIconButtonVariant: String, CaseIterable, Sendable {
  case standard, filled, tonal, outlined
}

/// Horizontal padding preset (IconButtonDefaults narrow / uniform / wide).
public enum M3EIconButtonWidth: String, CaseIterable, Sendable {
  case narrow, standard, wide
}

private struct IconButtonMetrics {
  var height: CGFloat
  var icon: CGFloat
  var narrow: CGFloat, standard: CGFloat, wide: CGFloat
  var square: String, pressed: String, selectedRound: String
  var outline: CGFloat

  func applying(_ o: M3EOverrides) -> IconButtonMetrics {
    var s = self
    if let v = o.height { s.height = v }
    if let v = o.iconSize { s.icon = v }
    if let v = o.paddingHorizontal { s.narrow = v; s.standard = v; s.wide = v }
    if let v = o.borderWidth { s.outline = v }
    return s
  }

  static func of(_ s: M3EButtonSize) -> IconButtonMetrics {
    switch s {
    case .extraSmall: return .init(height: 32, icon: 20, narrow: 4, standard: 6, wide: 10, square: "medium", pressed: "small", selectedRound: "medium", outline: 1)
    case .small: return .init(height: 40, icon: 24, narrow: 4, standard: 8, wide: 14, square: "medium", pressed: "small", selectedRound: "medium", outline: 1)
    case .medium: return .init(height: 56, icon: 24, narrow: 12, standard: 16, wide: 24, square: "large", pressed: "medium", selectedRound: "large", outline: 1)
    case .large: return .init(height: 96, icon: 32, narrow: 16, standard: 32, wide: 48, square: "extraLarge", pressed: "large", selectedRound: "extraLarge", outline: 2)
    case .extraLarge: return .init(height: 136, icon: 40, narrow: 32, standard: 48, wide: 72, square: "extraLarge", pressed: "large", selectedRound: "extraLarge", outline: 3)
    }
  }
}

/// M3 Expressive icon button.
///
///     M3EIconButton("star", variant: .filled) { favorite() }
public struct M3EIconButton: View {
  let core: M3EIconButtonCore

  public init(_ icon: String, size: M3EButtonSize = .small, width: M3EIconButtonWidth = .standard,
              variant: M3EIconButtonVariant = .standard, shape: M3EButtonShape = .round,
              accessibilityLabel: String? = nil, haptics: Bool = true, overrides: M3EOverrides = M3EOverrides(),
              action: @escaping () -> Void) {
    core = M3EIconButtonCore(icon: icon, checkedIcon: nil, size: size, width: width, variant: variant, shape: shape,
                             accessibilityLabel: accessibilityLabel, haptics: haptics, overrides: overrides,
                             isOn: nil, action: action)
  }

  public var body: some View { core }
}

/// M3 Expressive icon toggle button (shape and color change when checked).
///
///     M3EIconToggleButton("favorite_border", checkedIcon: "favorite", isOn: $liked, variant: .tonal)
public struct M3EIconToggleButton: View {
  let core: M3EIconButtonCore

  public init(_ icon: String, checkedIcon: String? = nil, isOn: Binding<Bool>, size: M3EButtonSize = .small,
              width: M3EIconButtonWidth = .standard, variant: M3EIconButtonVariant = .standard,
              shape: M3EButtonShape = .round, accessibilityLabel: String? = nil, haptics: Bool = true,
              overrides: M3EOverrides = M3EOverrides()) {
    core = M3EIconButtonCore(icon: icon, checkedIcon: checkedIcon, size: size, width: width, variant: variant,
                             shape: shape, accessibilityLabel: accessibilityLabel, haptics: haptics,
                             overrides: overrides, isOn: isOn, action: {})
  }

  public var body: some View { core }
}

struct M3EIconButtonCore: View {
  let icon: String
  let checkedIcon: String?
  let size: M3EButtonSize
  let width: M3EIconButtonWidth
  let variant: M3EIconButtonVariant
  let shape: M3EButtonShape
  let accessibilityLabel: String?
  let haptics: Bool
  let overrides: M3EOverrides
  let isOn: Binding<Bool>?
  let action: () -> Void

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var pressed = false

  private var toggleable: Bool { isOn != nil }
  private var checked: Bool { isOn?.wrappedValue ?? false }

  private func style(_ m: IconButtonMetrics) -> M3ESurfaceStyle {
    let c = theme.colors
    if !isEnabled {
      let hasContainer = variant == .filled || variant == .tonal
      return .init(container: hasContainer ? c.onSurface.opacity(0.10) : .clear, content: c.onSurface.opacity(0.38),
                   border: variant == .outlined ? c.outlineVariant : nil, borderWidth: variant == .outlined ? m.outline : 0)
    }
    let s: M3ESurfaceStyle
    switch variant {
    case .filled:
      s = toggleable && !checked ? .init(container: c.surfaceContainer, content: c.onSurfaceVariant)
        : .init(container: c.primary, content: c.onPrimary)
    case .tonal:
      s = toggleable && checked ? .init(container: c.secondary, content: c.onSecondary)
        : .init(container: c.secondaryContainer, content: c.onSecondaryContainer)
    case .outlined:
      s = toggleable && checked ? .init(container: c.inverseSurface, content: c.inverseOnSurface)
        : .init(container: .clear, content: c.onSurfaceVariant, border: c.outlineVariant, borderWidth: m.outline)
    case .standard:
      s = .init(container: .clear, content: toggleable && checked ? c.primary : c.onSurfaceVariant)
    }
    return overrides.apply(s, checked: toggleable && checked)
  }

  var body: some View {
    let m = IconButtonMetrics.of(size).applying(overrides)
    let full = m.height / 2
    let squareR = theme.shapes[m.square] ?? 12
    let checkedRest: CGFloat = shape == .square ? full : (theme.shapes[m.selectedRound] ?? 12)
    let radius = overrides.radius(rest: shape == .square ? squareR : full,
                                  pressed: theme.shapes[m.pressed] ?? 8,
                                  checked: toggleable ? checkedRest : nil,
                                  isPressed: pressed, isChecked: toggleable && checked)
    let pad = width == .narrow ? m.narrow : width == .wide ? m.wide : m.standard
    let iconName = checked ? (checkedIcon ?? icon) : icon

    return Button {
      if haptics { M3EHaptics.tap() }
      if let isOn { isOn.wrappedValue.toggle() }
      action()
    } label: {
      M3EIcon(name: iconName, size: m.icon)
        .m3eSymbolReplace()
        .padding(.horizontal, pad)
        .frame(height: m.height)
        .frame(minWidth: m.height)
        .m3eSurface(M3ECornerShape(radius), style: style(m), pressed: pressed, theme: theme)
        .animation(theme.motion.fastSpatial.animation, value: radius)
        .animation(theme.motion.defaultEffects.animation, value: checked)
    }
    .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    .accessibilityLabel(accessibilityLabel ?? iconName)
    .accessibilityAddTraits(toggleable && checked ? .isSelected : [])
  }
}
