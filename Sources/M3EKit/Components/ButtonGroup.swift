// SwiftUI port of the M3 Expressive ButtonGroup (standard + connected) from ButtonGroup.kt.
import SwiftUI

public struct M3EButtonGroupItem: Equatable {
  public var label: String
  public var icon: String?
  public var checkedIcon: String?
  public var disabled: Bool

  public init(_ label: String, icon: String? = nil, checkedIcon: String? = nil, disabled: Bool = false) {
    self.label = label
    self.icon = icon
    self.checkedIcon = checkedIcon
    self.disabled = disabled
  }
}

public enum M3EButtonGroupType: String, CaseIterable, Sendable {
  /// Segmented look: inner corners square off, the selected item rounds fully.
  case connected
  /// Spaced buttons: the pressed item grows while its neighbors yield space.
  case standard
}

public enum M3EButtonGroupSelectionMode: String, CaseIterable, Sendable {
  case single, multi, none
}

/// M3 Expressive button group.
///
///     M3EButtonGroup(items: [.init("Day"), .init("Week"), .init("Month")], selection: $range)
public struct M3EButtonGroup: View {
  let items: [M3EButtonGroupItem]
  @Binding var selection: Set<Int>
  let selectionMode: M3EButtonGroupSelectionMode
  let type: M3EButtonGroupType
  let size: M3EButtonSize
  let variant: M3EButtonVariant
  let fillWidth: Bool
  let haptics: Bool
  let overrides: M3EOverrides
  let onItemPress: ((Int) -> Void)?

  @Environment(\.m3eTheme) private var theme
  @State private var pressedIndex: Int?

  /// Selectable group (`single` or `multi`). `selection` holds the selected indices.
  public init(items: [M3EButtonGroupItem], selection: Binding<Set<Int>>,
              selectionMode: M3EButtonGroupSelectionMode = .single, type: M3EButtonGroupType = .connected,
              size: M3EButtonSize = .small, variant: M3EButtonVariant = .filled, fillWidth: Bool = false,
              haptics: Bool = true, overrides: M3EOverrides = M3EOverrides(), onItemPress: ((Int) -> Void)? = nil) {
    self.items = items
    self._selection = selection
    self.selectionMode = selectionMode
    self.type = type
    self.size = size
    self.variant = variant
    self.fillWidth = fillWidth
    self.haptics = haptics
    self.overrides = overrides
    self.onItemPress = onItemPress
  }

  /// Action-only group (no selection state).
  public init(items: [M3EButtonGroupItem], type: M3EButtonGroupType = .standard, size: M3EButtonSize = .small,
              variant: M3EButtonVariant = .filled, fillWidth: Bool = false, haptics: Bool = true,
              overrides: M3EOverrides = M3EOverrides(), onItemPress: @escaping (Int) -> Void) {
    self.init(items: items, selection: .constant([]), selectionMode: .none, type: type, size: size, variant: variant,
              fillWidth: fillWidth, haptics: haptics, overrides: overrides, onItemPress: onItemPress)
  }

  public var body: some View {
    let m = M3EButtonMetrics.of(size).applying(overrides)
    let connected = type == .connected
    HStack(spacing: overrides.gap ?? (connected ? 2 : 12)) {
      ForEach(Array(items.enumerated()), id: \.offset) { index, item in
        segment(index, item, m: m, connected: connected)
      }
    }
  }

  @ViewBuilder
  private func segment(_ index: Int, _ item: M3EButtonGroupItem, m: M3EButtonMetrics, connected: Bool) -> some View {
    let isChecked = selection.contains(index)
    let isPressed = pressedIndex == index
    let o = overrides
    let full = o.cornerRadius ?? m.height / 2
    let first = index == 0, last = index == items.count - 1
    let innerRest = theme.shapes.small
    let innerPressed = o.pressedCornerRadius ?? theme.shapes.extraSmall
    let inner = isChecked ? (o.checkedCornerRadius ?? m.height / 2) : (isPressed ? innerPressed : innerRest)
    let shape: M3ECornerShape = {
      if !connected {
        let square = theme.shapes[m.squareRadius] ?? 12
        return M3ECornerShape(isPressed ? (theme.shapes[m.pressedRadius] ?? 8) : (isChecked ? square : full))
      }
      return M3ECornerShape(leading: first ? full : inner, trailing: last ? full : inner)
    }()
    let toggle = selectionMode != .none
    let style = o.apply(M3EButtonColors.resolve(variant: variant, toggleable: toggle, checked: isChecked,
                                                disabled: item.disabled, theme: theme, size: m), checked: isChecked)
    let text = o.apply(theme.typography[m.textStyle])
    // Standard groups: the pressed button widens while its neighbors yield space (ButtonGroup "animateWidth").
    let extra: CGFloat = (!connected && isPressed) ? m.height * 0.15 : 0
    let icon = isChecked ? (item.checkedIcon ?? item.icon) : item.icon

    Button {
      if haptics { M3EHaptics.tap() }
      switch selectionMode {
      case .multi:
        if selection.contains(index) { selection.remove(index) } else { selection.insert(index) }
      case .single:
        selection = [index]
      case .none:
        break
      }
      onItemPress?(index)
    } label: {
      HStack(spacing: m.iconSpacing) {
        if let icon { M3EIcon(name: icon, size: m.iconSize) }
        if !item.label.isEmpty {
          Text(item.label).m3eFont(text).lineLimit(1).fixedSize()
        }
      }
      .padding(.horizontal, m.padding + extra / 2)
      .frame(height: m.height)
      .frame(maxWidth: fillWidth ? .infinity : nil)
      .m3eSurface(shape, style: style, pressed: isPressed, theme: theme)
      .animation(theme.motion.fastSpatial.animation, value: isPressed)
      .animation(theme.motion.defaultSpatial.animation, value: isChecked)
    }
    .buttonStyle(M3EPressReportingStyle(pressed: Binding(
      get: { pressedIndex == index },
      set: { pressedIndex = $0 ? index : (pressedIndex == index ? nil : pressedIndex) }
    )))
    .disabled(item.disabled)
    .accessibilityAddTraits(isChecked ? .isSelected : [])
  }
}
