// SwiftUI port of the M3 chips (Chip.kt): assist, filter, input and suggestion.
import SwiftUI

public enum M3EChipKind: String, CaseIterable, Sendable {
  /// Smart or automated action (e.g. "Add to calendar").
  case assist
  /// Toggles a filter; shows a check when selected.
  case filter
  /// A piece of user input (e.g. a contact); has a remove button.
  case input
  /// A dynamically generated suggestion.
  case suggestion
}

/// M3 chip.
///
///     M3EChip("Directions", kind: .assist, icon: "navigation") { route() }
///     M3EChip("Vegan", kind: .filter, selected: vegan) { vegan.toggle() }
///     M3EChip("Ada", kind: .input, icon: "person", onRemove: { remove() }) {}
public struct M3EChip: View {
  let label: String
  let kind: M3EChipKind
  let icon: String?
  let trailingIcon: String?
  let selected: Bool
  let elevated: Bool
  let haptics: Bool
  let overrides: M3EOverrides
  let onRemove: (() -> Void)?
  let action: () -> Void

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var pressed = false

  /// - Parameters:
  ///   - selected: filter and input chips: the selected (secondary container) style.
  ///   - elevated: elevated instead of outlined style.
  ///   - onRemove: input chips: shows a trailing close button.
  public init(_ label: String, kind: M3EChipKind = .assist, icon: String? = nil, trailingIcon: String? = nil,
              selected: Bool = false, elevated: Bool = false, haptics: Bool = true,
              overrides: M3EOverrides = M3EOverrides(), onRemove: (() -> Void)? = nil, action: @escaping () -> Void) {
    self.label = label
    self.kind = kind
    self.icon = icon
    self.trailingIcon = trailingIcon
    self.selected = selected
    self.elevated = elevated
    self.haptics = haptics
    self.overrides = overrides
    self.onRemove = onRemove
    self.action = action
  }

  public var body: some View {
    let c = theme.colors
    let o = overrides
    let isSelected = selected && (kind == .filter || kind == .input)
    let leading = kind == .filter && isSelected ? "check" : icon
    let height = o.height ?? 32
    let iconSize = o.iconSize ?? 18
    let text = o.apply(theme.typography["labelLarge"])
    let content = isSelected ? (o.checkedContentColor ?? c.onSecondaryContainer) : (o.contentColor ?? (kind == .assist ? c.onSurface : c.onSurfaceVariant))
    let iconTint = isSelected ? content : (kind == .assist ? c.primary : c.onSurfaceVariant)
    let container: Color = isSelected ? (o.checkedContainerColor ?? c.secondaryContainer)
      : (o.containerColor ?? (elevated ? c.surfaceContainerLow : .clear))
    let border: Color? = isSelected || elevated ? nil : (o.borderColor ?? c.outlineVariant)
    let radius = o.cornerRadius ?? (kind == .input && icon == "person" ? height / 2 : 8)
    let shape = M3ECornerShape(radius)

    Button {
      if haptics { M3EHaptics.tap() }
      action()
    } label: {
      HStack(spacing: o.iconSpacing ?? 8) {
        if let leading {
          M3EIcon(name: leading, size: iconSize).foregroundStyle(iconTint)
            .transition(.scale.combined(with: .opacity))
        }
        Text(label).m3eFont(text).lineLimit(1).fixedSize()
        if let trailingIcon, onRemove == nil {
          M3EIcon(name: trailingIcon, size: iconSize).foregroundStyle(iconTint)
        }
        if let onRemove {
          Button {
            if haptics { M3EHaptics.tap() }
            onRemove()
          } label: {
            M3EIcon(name: "close", size: iconSize).foregroundStyle(iconTint)
              .frame(width: 24, height: 24).contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          .accessibilityLabel("Remove \(label)")
        }
      }
      .padding(.leading, leading != nil ? 8 : (o.paddingHorizontal ?? 16))
      .padding(.trailing, (trailingIcon != nil || onRemove != nil) ? 8 : (o.paddingHorizontal ?? 16))
      .frame(height: height)
      .foregroundStyle(content)
      .background(
        ZStack {
          shape.fill(container)
          shape.fill(content.opacity(pressed ? 0.10 : 0))
          if let border { shape.m3eStrokeBorder(border, lineWidth: o.borderWidth ?? 1) }
        }
        .shadow(color: .black.opacity(elevated && !isSelected ? 0.18 : 0), radius: o.elevation ?? 1, y: 1)
      )
      .contentShape(shape)
      .opacity(isEnabled ? 1 : 0.38)
      .animation(theme.motion.fastSpatial.animation, value: isSelected)
    }
    .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    .frame(minHeight: 48)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }
}
