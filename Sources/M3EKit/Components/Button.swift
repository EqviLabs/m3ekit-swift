// SwiftUI port of the M3 Expressive Button / ToggleButton family (Button.kt, ToggleButton.kt).
import SwiftUI

/// M3E button sizes (ButtonXSmall…XLargeTokens).
public enum M3EButtonSize: String, CaseIterable, Sendable {
  case extraSmall, small, medium, large, extraLarge
}

public enum M3EButtonVariant: String, CaseIterable, Sendable {
  case filled, tonal, elevated, outlined, text
}

/// Resting shape. Toggle buttons morph to the other one when checked.
public enum M3EButtonShape: String, CaseIterable, Sendable {
  case round, square
}

/// Size tokens shared by buttons, button groups and split buttons.
struct M3EButtonMetrics {
  var height: CGFloat
  var padding: CGFloat
  var iconPadding: CGFloat
  var iconSize: CGFloat
  var iconSpacing: CGFloat
  var squareRadius: String
  var pressedRadius: String
  var outlineWidth: CGFloat
  var textStyle: String

  func applying(_ o: M3EOverrides) -> M3EButtonMetrics {
    var s = self
    if let v = o.height { s.height = v }
    if let v = o.paddingHorizontal { s.padding = v; s.iconPadding = v }
    if let v = o.iconSize { s.iconSize = v }
    if let v = o.iconSpacing { s.iconSpacing = v }
    if let v = o.borderWidth { s.outlineWidth = v }
    return s
  }

  static func of(_ s: M3EButtonSize) -> M3EButtonMetrics {
    switch s {
    case .extraSmall:
      return M3EButtonMetrics(height: 32, padding: 12, iconPadding: 12, iconSize: 20, iconSpacing: 4, squareRadius: "medium", pressedRadius: "small", outlineWidth: 1, textStyle: "labelLarge")
    case .small:
      return M3EButtonMetrics(height: 40, padding: 16, iconPadding: 12, iconSize: 20, iconSpacing: 8, squareRadius: "medium", pressedRadius: "small", outlineWidth: 1, textStyle: "labelLarge")
    case .medium:
      return M3EButtonMetrics(height: 56, padding: 24, iconPadding: 24, iconSize: 24, iconSpacing: 8, squareRadius: "large", pressedRadius: "medium", outlineWidth: 1, textStyle: "titleMedium")
    case .large:
      return M3EButtonMetrics(height: 96, padding: 48, iconPadding: 48, iconSize: 32, iconSpacing: 12, squareRadius: "extraLarge", pressedRadius: "large", outlineWidth: 2, textStyle: "headlineSmall")
    case .extraLarge:
      return M3EButtonMetrics(height: 136, padding: 64, iconPadding: 64, iconSize: 40, iconSpacing: 16, squareRadius: "extraLarge", pressedRadius: "large", outlineWidth: 3, textStyle: "headlineLarge")
    }
  }
}

/// Resolves M3 container/content colors for a variant + toggle state.
enum M3EButtonColors {
  static func resolve(variant: M3EButtonVariant, toggleable: Bool, checked: Bool, disabled: Bool, theme: M3ETheme,
                      size: M3EButtonMetrics) -> M3ESurfaceStyle {
    let c = theme.colors
    if disabled {
      let hasContainer = variant != .text && variant != .outlined
      return M3ESurfaceStyle(
        container: hasContainer ? c.onSurface.opacity(0.10) : .clear,
        content: c.onSurface.opacity(0.38),
        border: variant == .outlined ? c.outlineVariant : nil,
        borderWidth: variant == .outlined ? size.outlineWidth : 0
      )
    }
    if toggleable {
      switch variant {
      case .tonal:
        return checked ? .init(container: c.secondary, content: c.onSecondary)
          : .init(container: c.secondaryContainer, content: c.onSecondaryContainer)
      case .elevated:
        return checked ? .init(container: c.primary, content: c.onPrimary, shadow: 1)
          : .init(container: c.surfaceContainerLow, content: c.primary, shadow: 1)
      case .outlined:
        return checked ? .init(container: c.inverseSurface, content: c.inverseOnSurface)
          : .init(container: .clear, content: c.onSurfaceVariant, border: c.outlineVariant, borderWidth: size.outlineWidth)
      case .text:
        return .init(container: .clear, content: checked ? c.primary : c.onSurfaceVariant)
      case .filled:
        return checked ? .init(container: c.primary, content: c.onPrimary)
          : .init(container: c.surfaceContainer, content: c.onSurfaceVariant)
      }
    }
    switch variant {
    case .tonal: return .init(container: c.secondaryContainer, content: c.onSecondaryContainer)
    case .elevated: return .init(container: c.surfaceContainerLow, content: c.primary, shadow: 1)
    case .outlined: return .init(container: .clear, content: c.onSurfaceVariant, border: c.outlineVariant, borderWidth: size.outlineWidth)
    case .text: return .init(container: .clear, content: c.primary)
    case .filled: return .init(container: c.primary, content: c.onPrimary)
    }
  }
}

/// M3 Expressive button: shape morphs on press, spring motion, five sizes, five variants.
///
///     M3EButton("Continue", icon: "arrow_forward", size: .medium) { next() }
public struct M3EButton: View {
  let label: String
  let icon: String?
  let trailingIcon: String?
  let size: M3EButtonSize
  let variant: M3EButtonVariant
  let shape: M3EButtonShape
  let fillWidth: Bool
  let haptics: Bool
  let overrides: M3EOverrides
  let action: () -> Void

  public init(_ label: String, icon: String? = nil, trailingIcon: String? = nil, size: M3EButtonSize = .small,
              variant: M3EButtonVariant = .filled, shape: M3EButtonShape = .round, fillWidth: Bool = false,
              haptics: Bool = true, overrides: M3EOverrides = M3EOverrides(), action: @escaping () -> Void) {
    self.label = label
    self.icon = icon
    self.trailingIcon = trailingIcon
    self.size = size
    self.variant = variant
    self.shape = shape
    self.fillWidth = fillWidth
    self.haptics = haptics
    self.overrides = overrides
    self.action = action
  }

  public var body: some View {
    M3EButtonCore(label: label, icon: icon, trailingIcon: trailingIcon, size: size, variant: variant, shape: shape,
                  fillWidth: fillWidth, haptics: haptics, overrides: overrides, isOn: nil, action: action)
  }
}

/// M3 Expressive toggle button: round buttons morph to square when checked, square ones to round.
///
///     M3EToggleButton("Bold", icon: "format_bold", isOn: $bold)
public struct M3EToggleButton: View {
  let label: String
  let icon: String?
  let trailingIcon: String?
  let size: M3EButtonSize
  let variant: M3EButtonVariant
  let shape: M3EButtonShape
  let fillWidth: Bool
  let haptics: Bool
  let overrides: M3EOverrides
  @Binding var isOn: Bool

  public init(_ label: String, icon: String? = nil, trailingIcon: String? = nil, isOn: Binding<Bool>,
              size: M3EButtonSize = .small, variant: M3EButtonVariant = .filled, shape: M3EButtonShape = .round,
              fillWidth: Bool = false, haptics: Bool = true, overrides: M3EOverrides = M3EOverrides()) {
    self.label = label
    self.icon = icon
    self.trailingIcon = trailingIcon
    self._isOn = isOn
    self.size = size
    self.variant = variant
    self.shape = shape
    self.fillWidth = fillWidth
    self.haptics = haptics
    self.overrides = overrides
  }

  public var body: some View {
    M3EButtonCore(label: label, icon: icon, trailingIcon: trailingIcon, size: size, variant: variant, shape: shape,
                  fillWidth: fillWidth, haptics: haptics, overrides: overrides, isOn: $isOn, action: {})
  }
}

struct M3EButtonCore: View {
  let label: String
  let icon: String?
  let trailingIcon: String?
  let size: M3EButtonSize
  let variant: M3EButtonVariant
  let shape: M3EButtonShape
  let fillWidth: Bool
  let haptics: Bool
  let overrides: M3EOverrides
  let isOn: Binding<Bool>?
  let action: () -> Void

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var pressed = false

  private var toggleable: Bool { isOn != nil }
  private var checked: Bool { isOn?.wrappedValue ?? false }

  var body: some View {
    let o = overrides
    let m = M3EButtonMetrics.of(size).applying(o)
    let full = m.height / 2
    let square = theme.shapes[m.squareRadius] ?? 12
    let checkedRadius: CGFloat = shape == .square ? full : square
    let radius = o.radius(rest: shape == .square ? square : full,
                          pressed: theme.shapes[m.pressedRadius] ?? 8,
                          checked: toggleable ? checkedRadius : nil,
                          isPressed: pressed, isChecked: toggleable && checked)
    var style = M3EButtonColors.resolve(variant: variant, toggleable: toggleable, checked: checked,
                                        disabled: !isEnabled, theme: theme, size: m)
    if isEnabled { style = o.apply(style, checked: checked) }
    let text = o.apply(theme.typography[m.textStyle])

    return Button {
      if haptics { M3EHaptics.tap() }
      if let isOn { isOn.wrappedValue.toggle() }
      action()
    } label: {
      HStack(spacing: m.iconSpacing) {
        if let icon, !icon.isEmpty { M3EIcon(name: icon, size: m.iconSize) }
        if !label.isEmpty {
          Text(label).m3eFont(text).lineLimit(1).fixedSize()
        }
        if let trailingIcon, !trailingIcon.isEmpty { M3EIcon(name: trailingIcon, size: m.iconSize) }
      }
      .padding(.leading, icon != nil ? m.iconPadding : m.padding)
      .padding(.trailing, trailingIcon != nil ? m.iconPadding : m.padding)
      .frame(minHeight: m.height)
      .frame(maxWidth: fillWidth ? .infinity : nil)
      .m3eSurface(M3ECornerShape(radius), style: style, pressed: pressed, theme: theme)
      .animation(theme.motion.fastSpatial.animation, value: radius)
      .animation(theme.motion.defaultEffects.animation, value: checked)
    }
    .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    .accessibilityAddTraits(toggleable && checked ? .isSelected : [])
  }
}
