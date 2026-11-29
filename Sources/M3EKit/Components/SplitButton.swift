// SwiftUI port of the M3 Expressive SplitButton (SplitButton.kt).
import SwiftUI

/// M3 Expressive split button: a leading action plus a trailing button that opens a menu.
///
///     M3ESplitButton("Send", icon: "send", menuItems: [.init("Schedule send", icon: "schedule") { schedule() }]) {
///       send()
///     }
public struct M3ESplitButton: View {
  let label: String
  let icon: String?
  let trailingIcon: String
  let size: M3EButtonSize
  let variant: M3EButtonVariant
  let menuItems: [M3EMenuItem]
  let haptics: Bool
  let overrides: M3EOverrides
  let menuOverrides: M3EOverrides
  let trailingAction: (() -> Void)?
  let expanded: Bool
  let action: () -> Void

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var leadingPressed = false
  @State private var trailingPressed = false
  @State private var menuOpen = false

  /// - Parameters:
  ///   - menuItems: shown when the trailing button is tapped. Leave empty and use `trailingAction` to handle it yourself.
  ///   - expanded: shows the trailing button in its open state (chevron flipped, fully round), e.g.
  ///     while your own menu for it is showing.
  ///   - trailingAction: called when the trailing button is tapped (before the menu opens).
  public init(_ label: String, icon: String? = nil, trailingIcon: String = "keyboard_arrow_down",
              size: M3EButtonSize = .small, variant: M3EButtonVariant = .filled, menuItems: [M3EMenuItem] = [],
              haptics: Bool = true, overrides: M3EOverrides = M3EOverrides(),
              menuOverrides: M3EOverrides = M3EOverrides(), expanded: Bool = false,
              trailingAction: (() -> Void)? = nil, action: @escaping () -> Void) {
    self.label = label
    self.icon = icon
    self.trailingIcon = trailingIcon
    self.size = size
    self.variant = variant == .text ? .filled : variant
    self.menuItems = menuItems
    self.haptics = haptics
    self.overrides = overrides
    self.menuOverrides = menuOverrides
    self.trailingAction = trailingAction
    self.expanded = expanded
    self.action = action
  }

  public var body: some View {
    let o = overrides
    let m = M3EButtonMetrics.of(size).applying(o)
    let full = o.cornerRadius ?? m.height / 2
    let inner = theme.shapes.extraSmall
    let innerPressed = o.pressedCornerRadius ?? theme.shapes.medium
    let isOpen = menuOpen || expanded
    let style = o.apply(M3EButtonColors.resolve(variant: variant, toggleable: false, checked: false,
                                                disabled: !isEnabled, theme: theme, size: m))
    let text = o.apply(theme.typography[m.textStyle])
    let leadingInner = leadingPressed ? innerPressed : inner
    let trailingInner = isOpen ? m.height / 2 : (trailingPressed ? innerPressed : inner)

    HStack(spacing: o.gap ?? 2) {
      Button {
        if haptics { M3EHaptics.tap() }
        action()
      } label: {
        HStack(spacing: m.iconSpacing) {
          if let icon { M3EIcon(name: icon, size: m.iconSize) }
          Text(label).m3eFont(text).lineLimit(1).fixedSize()
        }
        .padding(.leading, icon != nil ? m.iconPadding : m.padding)
        .padding(.trailing, max(12, m.padding * 0.75))
        .frame(height: m.height)
        .m3eSurface(M3ECornerShape(leading: full, trailing: leadingInner), style: style, pressed: leadingPressed, theme: theme)
        .animation(theme.motion.fastSpatial.animation, value: leadingInner)
      }
      .buttonStyle(M3EPressReportingStyle(pressed: $leadingPressed))

      Button {
        if haptics { M3EHaptics.tap() }
        trailingAction?()
        if !menuItems.isEmpty { menuOpen = true }
      } label: {
        M3EIcon(name: trailingIcon, size: m.iconSize + 2)
          .rotationEffect(.degrees(isOpen ? 180 : 0))
          .padding(.horizontal, max(13, m.padding * 0.8))
          .frame(height: m.height)
          .m3eSurface(M3ECornerShape(leading: trailingInner, trailing: full), style: style, pressed: trailingPressed, theme: theme)
          .animation(theme.motion.fastSpatial.animation, value: trailingInner)
          .animation(theme.motion.defaultSpatial.animation, value: isOpen)
      }
      .buttonStyle(M3EPressReportingStyle(pressed: $trailingPressed))
      .accessibilityLabel("More options")
    }
    .m3eMenu(isPresented: $menuOpen, items: menuItems, overrides: menuOverrides)
  }
}
