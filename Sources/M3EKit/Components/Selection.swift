// SwiftUI ports of the M3 Switch, Checkbox and RadioButton (Switch.kt, Checkbox.kt, RadioButton.kt).
import SwiftUI

// MARK: - Switch

/// M3 switch: the thumb grows when checked (and while pressed) and can show icons.
///
///     M3ESwitch(isOn: $wifi)
///     M3ESwitch(isOn: $wifi, icons: true)             // check / close icons in the thumb
///     M3ESwitch(isOn: $wifi, checkedIcon: "wifi")      // custom icon when checked
public struct M3ESwitch: View {
  @Binding var isOn: Bool
  let checkedIcon: String?
  let uncheckedIcon: String?
  let haptics: Bool
  let accessibilityLabel: String?
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var pressed = false

  /// - Parameters:
  ///   - icons: shows the M3 default icons (check when on, close when off).
  ///   - checkedIcon / uncheckedIcon: custom thumb icons (override `icons`).
  public init(isOn: Binding<Bool>, icons: Bool = false, checkedIcon: String? = nil, uncheckedIcon: String? = nil,
              haptics: Bool = true, accessibilityLabel: String? = nil, overrides: M3EOverrides = M3EOverrides()) {
    self._isOn = isOn
    self.checkedIcon = checkedIcon ?? (icons ? "check" : nil)
    self.uncheckedIcon = uncheckedIcon ?? (icons ? "close" : nil)
    self.haptics = haptics
    self.accessibilityLabel = accessibilityLabel
    self.overrides = overrides
  }

  public var body: some View {
    let c = theme.colors
    let on = isOn
    let icon = on ? checkedIcon : uncheckedIcon
    let thumb: CGFloat = pressed ? 28 : (on || icon != nil ? 24 : 16)
    let track = on ? (overrides.checkedContainerColor ?? c.primary) : (overrides.containerColor ?? c.surfaceContainerHighest)
    let thumbColor = on ? (overrides.checkedContentColor ?? c.onPrimary) : (overrides.contentColor ?? c.outline)
    let iconColor = on ? c.onPrimaryContainer : c.surfaceContainerHighest

    Button {
      if haptics { M3EHaptics.tap() }
      isOn.toggle()
    } label: {
      ZStack(alignment: on ? .trailing : .leading) {
        Capsule()
          .fill(track)
          .overlay(Capsule().strokeBorder(on ? Color.clear : c.outline, lineWidth: 2))
        ZStack {
          Circle().fill(thumbColor)
          if let icon { M3EIcon(name: icon, size: 16).foregroundStyle(iconColor) }
        }
        .frame(width: thumb, height: thumb)
        .background(Circle().fill((on ? c.primary : c.onSurface).opacity(pressed ? 0.10 : 0)).frame(width: 40, height: 40))
        .padding(.horizontal, (32 - thumb) / 2)
      }
      .frame(width: 52, height: 32)
      .opacity(isEnabled ? 1 : 0.38)
      .animation(theme.motion.fastSpatial.animation, value: on)
      .animation(theme.motion.fastSpatial.animation, value: pressed)
      .frame(minWidth: 48, minHeight: 48)
      .contentShape(Rectangle())
    }
    .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    .accessibilityLabel(accessibilityLabel ?? "")
    .accessibilityValue(on ? "On" : "Off")
    .accessibilityAddTraits(.isButton)
  }
}

// MARK: - Checkbox

public enum M3ECheckboxState: String, CaseIterable, Sendable {
  case unchecked, checked, indeterminate
}

/// M3 checkbox with checked, unchecked and indeterminate states.
///
///     M3ECheckbox(isChecked: $agree)
///     M3ECheckbox(state: $all) { all = all == .checked ? .unchecked : .checked }
public struct M3ECheckbox: View {
  let state: M3ECheckboxState
  let error: Bool
  let haptics: Bool
  let accessibilityLabel: String?
  let overrides: M3EOverrides
  let action: () -> Void

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var pressed = false

  /// Two-state checkbox.
  public init(isChecked: Binding<Bool>, error: Bool = false, haptics: Bool = true, accessibilityLabel: String? = nil,
              overrides: M3EOverrides = M3EOverrides()) {
    self.state = isChecked.wrappedValue ? .checked : .unchecked
    self.error = error
    self.haptics = haptics
    self.accessibilityLabel = accessibilityLabel
    self.overrides = overrides
    self.action = { isChecked.wrappedValue.toggle() }
  }

  /// Tri-state checkbox; `action` decides the next state.
  public init(state: M3ECheckboxState, error: Bool = false, haptics: Bool = true, accessibilityLabel: String? = nil,
              overrides: M3EOverrides = M3EOverrides(), action: @escaping () -> Void) {
    self.state = state
    self.error = error
    self.haptics = haptics
    self.accessibilityLabel = accessibilityLabel
    self.overrides = overrides
    self.action = action
  }

  public var body: some View {
    let c = theme.colors
    let selected = state != .unchecked
    let accent = error ? c.error : (overrides.checkedContainerColor ?? c.primary)
    let mark = error ? c.onError : (overrides.checkedContentColor ?? c.onPrimary)
    let border = error ? c.error : (overrides.borderColor ?? c.onSurfaceVariant)

    Button {
      if haptics { M3EHaptics.tap() }
      action()
    } label: {
      ZStack {
        Circle().fill((selected ? accent : c.onSurface).opacity(pressed ? 0.10 : 0)).frame(width: 40, height: 40)
        RoundedRectangle(cornerRadius: overrides.cornerRadius ?? 2)
          .fill(selected ? accent : .clear)
          .overlay(RoundedRectangle(cornerRadius: overrides.cornerRadius ?? 2)
            .strokeBorder(selected ? Color.clear : border, lineWidth: 2))
          .frame(width: 18, height: 18)
        M3ECheckmark(progress: state == .checked ? 1 : 0, indeterminate: state == .indeterminate)
          .stroke(mark, style: StrokeStyle(lineWidth: 2, lineCap: .square, lineJoin: .miter))
          .frame(width: 18, height: 18)
      }
      .frame(width: 48, height: 48)
      .opacity(isEnabled ? 1 : 0.38)
      .contentShape(Rectangle())
      .animation(theme.motion.fastEffects.animation, value: state)
    }
    .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    .accessibilityLabel(accessibilityLabel ?? "")
    .accessibilityValue(state == .checked ? "Checked" : state == .indeterminate ? "Mixed" : "Unchecked")
  }
}

/// The checkmark draws in as `progress` goes 0 → 1; indeterminate shows a dash.
private struct M3ECheckmark: Shape {
  var progress: Double
  let indeterminate: Bool

  var animatableData: Double {
    get { progress }
    set { progress = newValue }
  }

  func path(in rect: CGRect) -> Path {
    var p = Path()
    let w = rect.width, h = rect.height
    if indeterminate {
      p.move(to: CGPoint(x: w * 0.25, y: h / 2))
      p.addLine(to: CGPoint(x: w * 0.75, y: h / 2))
      return p
    }
    guard progress > 0 else { return p }
    let a = CGPoint(x: w * 0.22, y: h * 0.52), b = CGPoint(x: w * 0.42, y: h * 0.72), c = CGPoint(x: w * 0.80, y: h * 0.32)
    p.move(to: a)
    let first = min(progress / 0.4, 1)
    p.addLine(to: CGPoint(x: a.x + (b.x - a.x) * first, y: a.y + (b.y - a.y) * first))
    if progress > 0.4 {
      let second = (progress - 0.4) / 0.6
      p.addLine(to: CGPoint(x: b.x + (c.x - b.x) * second, y: b.y + (c.y - b.y) * second))
    }
    return p
  }
}

// MARK: - Radio button

/// M3 radio button.
///
///     ForEach(sizes, id: \.self) { s in
///       M3ERadioButton(selected: size == s) { size = s }
///     }
public struct M3ERadioButton: View {
  let selected: Bool
  let haptics: Bool
  let accessibilityLabel: String?
  let overrides: M3EOverrides
  let action: () -> Void

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var pressed = false

  public init(selected: Bool, haptics: Bool = true, accessibilityLabel: String? = nil,
              overrides: M3EOverrides = M3EOverrides(), action: @escaping () -> Void) {
    self.selected = selected
    self.haptics = haptics
    self.accessibilityLabel = accessibilityLabel
    self.overrides = overrides
    self.action = action
  }

  public var body: some View {
    let c = theme.colors
    let color = selected ? (overrides.checkedContainerColor ?? c.primary) : (overrides.borderColor ?? c.onSurfaceVariant)
    Button {
      if haptics { M3EHaptics.tap() }
      action()
    } label: {
      ZStack {
        Circle().fill(color.opacity(pressed ? 0.10 : 0)).frame(width: 40, height: 40)
        Circle().strokeBorder(color, lineWidth: 2).frame(width: 20, height: 20)
        Circle().fill(color).frame(width: selected ? 10 : 0, height: selected ? 10 : 0)
      }
      .frame(width: 48, height: 48)
      .opacity(isEnabled ? 1 : 0.38)
      .contentShape(Rectangle())
      .animation(theme.motion.fastSpatial.animation, value: selected)
    }
    .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    .accessibilityLabel(accessibilityLabel ?? "")
    .accessibilityAddTraits(selected ? [.isSelected] : [])
  }
}
