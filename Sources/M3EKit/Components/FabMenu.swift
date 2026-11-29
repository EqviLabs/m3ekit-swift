// SwiftUI port of the M3 Expressive FloatingActionButtonMenu + ToggleFloatingActionButton.
import SwiftUI

public struct M3EFabMenuItem {
  public var label: String
  public var icon: String?
  public var action: () -> Void

  public init(_ label: String, icon: String? = nil, action: @escaping () -> Void) {
    self.label = label
    self.icon = icon
    self.action = action
  }
}

public enum M3EFabMenuColor: String, CaseIterable, Sendable {
  case primary, secondary, tertiary
}

/// M3 Expressive FAB menu: a toggle FAB that morphs into a close button and staggers its items in.
///
///     M3EFabMenu(isExpanded: $open, items: [
///       .init("Reply", icon: "send") { reply() },
///       .init("Share", icon: "share") { share() },
///     ])
public struct M3EFabMenu: View {
  @Binding var isExpanded: Bool
  let items: [M3EFabMenuItem]
  let icon: String
  let checkedIcon: String
  let size: M3EFabSize
  let color: M3EFabMenuColor
  let alignment: HorizontalAlignment
  let collapsesOnSelect: Bool
  let haptics: Bool
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme
  @State private var pressed = false
  /// Drives layout. Grows immediately on open, shrinks only after the close animation, so the
  /// frame never clips the animating items.
  @State private var layoutExpanded = false
  /// Drives the visuals (a beat after layout on open).
  @State private var visualExpanded = false

  public init(isExpanded: Binding<Bool>, items: [M3EFabMenuItem], icon: String = "add", checkedIcon: String = "close",
              size: M3EFabSize = .baseline, color: M3EFabMenuColor = .primary, alignment: HorizontalAlignment = .trailing,
              collapsesOnSelect: Bool = true, haptics: Bool = true, overrides: M3EOverrides = M3EOverrides()) {
    self._isExpanded = isExpanded
    self.items = items
    self.icon = icon
    self.checkedIcon = checkedIcon
    self.size = size
    self.color = color
    self.alignment = alignment
    self.collapsesOnSelect = collapsesOnSelect
    self.haptics = haptics
    self.overrides = overrides
  }

  private typealias Palette = (container: Color, onContainer: Color, solid: Color, onSolid: Color)

  private var palette: Palette {
    let c = theme.colors
    switch color {
    case .secondary: return (c.secondaryContainer, c.onSecondaryContainer, c.secondary, c.onSecondary)
    case .tertiary: return (c.tertiaryContainer, c.onTertiaryContainer, c.tertiary, c.onTertiary)
    case .primary: return (c.primaryContainer, c.onPrimaryContainer, c.primary, c.onPrimary)
    }
  }

  private var frameAlignment: Alignment {
    alignment == .leading ? .bottomLeading : alignment == .center ? .bottom : .bottomTrailing
  }

  private var scaleAnchor: UnitPoint {
    alignment == .leading ? .bottomLeading : alignment == .center ? .bottom : .bottomTrailing
  }

  @ViewBuilder
  private func itemsColumn(_ pal: Palette, visible: Bool, interactive: Bool) -> some View {
    let o = overrides
    let text = o.apply(theme.typography["titleMedium"])
    let itemHeight = o.height ?? 56
    let count = items.count
    VStack(alignment: alignment, spacing: o.gap ?? 4) {
      ForEach(Array(items.enumerated()), id: \.offset) { index, item in
        // Items closest to the FAB move first (Compose staggers bottom-up).
        let order = Double(count - 1 - index)
        Button {
          if haptics { M3EHaptics.tap() }
          item.action()
          if collapsesOnSelect { isExpanded = false }
        } label: {
          HStack(spacing: o.iconSpacing ?? 8) {
            if let icon = item.icon { M3EIcon(name: icon, size: o.iconSize ?? 24) }
            Text(item.label).m3eFont(text).lineLimit(1).fixedSize()
          }
          .padding(.horizontal, o.paddingHorizontal ?? 24)
          .frame(height: itemHeight)
          .foregroundStyle(o.contentColor ?? pal.onContainer)
          .background(RoundedRectangle(cornerRadius: o.cornerRadius ?? itemHeight / 2, style: .continuous)
            .fill(o.containerColor ?? pal.container))
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!interactive)
        .opacity(visible ? 1 : 0)
        .scaleEffect(visible ? 1 : 0.5, anchor: scaleAnchor)
        .offset(y: visible ? 0 : CGFloat(order + 1) * 12)
        .animation(visible
                   ? theme.motion.fastSpatial.animation.delay(order * 0.03)
                   : theme.motion.fastEffects.animation.delay(Double(index) * 0.015),
                   value: visible)
      }
    }
  }

  public var body: some View {
    let pal = palette
    let fab = M3EFabMetrics.of(size)
    let expanded = visualExpanded
    // ToggleFloatingActionButton: container shrinks to 56 and becomes a circle when checked.
    let toggleSize: CGFloat = expanded ? 56 : fab.size
    let toggleRadius: CGFloat = expanded ? 28 : (theme.shapes[fab.radius] ?? 16)

    let fabButton = Button {
      if haptics { M3EHaptics.tap() }
      isExpanded.toggle()
    } label: {
      ZStack {
        M3EIcon(name: icon, size: fab.icon)
          .opacity(expanded ? 0 : 1)
          .rotationEffect(.degrees(expanded ? 90 : 0))
        M3EIcon(name: checkedIcon, size: 20)
          .opacity(expanded ? 1 : 0)
          .rotationEffect(.degrees(expanded ? 0 : -90))
      }
      .frame(width: toggleSize, height: toggleSize)
      .m3eSurface(M3ECornerShape(toggleRadius),
                  style: .init(container: expanded ? pal.solid : pal.container,
                               content: expanded ? pal.onSolid : pal.onContainer, shadow: 6),
                  pressed: pressed, theme: theme)
      .animation(theme.motion.defaultSpatial.animation, value: expanded)
    }
    .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    .frame(width: fab.size, height: fab.size, alignment: .center)
    .accessibilityLabel(expanded ? "Close menu" : "Open menu")

    // Invisible layout copy decides the frame; the animated content overlays it.
    return VStack(alignment: alignment, spacing: 8) {
      if layoutExpanded { itemsColumn(pal, visible: false, interactive: false) }
      Color.clear.frame(width: fab.size, height: fab.size)
    }
    .hidden()
    .overlay(alignment: frameAlignment) {
      VStack(alignment: alignment, spacing: 8) {
        if layoutExpanded { itemsColumn(pal, visible: expanded, interactive: expanded) }
        fabButton
      }
    }
    .onAppear {
      layoutExpanded = isExpanded
      visualExpanded = isExpanded
    }
    .m3eOnChange(of: isExpanded) { setExpanded($0) }
  }

  private func setExpanded(_ value: Bool) {
    if value {
      // Grow the frame first with nothing visible changing, then start the open animation once the
      // new frame is in place. Doing both in one pass animated the FAB's position along with the items.
      var t = Transaction()
      t.disablesAnimations = true
      withTransaction(t) { layoutExpanded = true }
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { if isExpanded { visualExpanded = true } }
    } else {
      visualExpanded = false
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
        if !isExpanded { layoutExpanded = false }
      }
    }
  }
}
