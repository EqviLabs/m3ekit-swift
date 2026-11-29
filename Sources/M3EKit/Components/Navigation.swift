// SwiftUI ports of the M3 Expressive ShortNavigationBar and WideNavigationRail
// (NavigationBar.kt, WideNavigationRail.kt).
import SwiftUI

public struct M3ENavigationItem: Equatable {
  public var label: String
  public var icon: String
  public var selectedIcon: String?
  public var badge: String?
  public var disabled: Bool

  /// - selectedIcon: e.g. a filled variant shown while selected.
  /// - badge: `""` for a dot, text for a large badge.
  public init(_ label: String, icon: String, selectedIcon: String? = nil, badge: String? = nil, disabled: Bool = false) {
    self.label = label
    self.icon = icon
    self.selectedIcon = selectedIcon
    self.badge = badge
    self.disabled = disabled
  }
}

public enum M3ENavigationItemLayout: String, CaseIterable, Sendable {
  /// Icon above label (compact widths).
  case vertical
  /// Icon beside label inside the indicator pill (medium widths).
  case horizontal
}

// MARK: - Navigation bar

/// M3 Expressive navigation bar (short, 64pt).
///
///     M3ENavigationBar(items: [.init("Home", icon: "home"), .init("Inbox", icon: "inbox", badge: "3")],
///                      selection: $tab)
public struct M3ENavigationBar: View {
  let items: [M3ENavigationItem]
  @Binding var selection: Int
  let itemLayout: M3ENavigationItemLayout
  let haptics: Bool
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme

  public init(items: [M3ENavigationItem], selection: Binding<Int>, itemLayout: M3ENavigationItemLayout = .vertical,
              haptics: Bool = true, overrides: M3EOverrides = M3EOverrides()) {
    self.items = items
    self._selection = selection
    self.itemLayout = itemLayout
    self.haptics = haptics
    self.overrides = overrides
  }

  public var body: some View {
    HStack(spacing: 0) {
      ForEach(Array(items.enumerated()), id: \.offset) { index, item in
        M3ENavigationItemView(item: item, selected: index == selection, layout: itemLayout, wide: false,
                              haptics: haptics, overrides: overrides, theme: theme) { selection = index }
          .frame(maxWidth: .infinity)
      }
    }
    .frame(height: overrides.height ?? 64)
    .padding(.horizontal, itemLayout == .horizontal ? 16 : 0)
    .background((overrides.containerColor ?? theme.colors.surfaceContainer).ignoresSafeArea(edges: .bottom))
  }
}

// MARK: - Navigation rail

/// M3 Expressive navigation rail: collapsed (96pt, icons over labels) or expanded
/// (220–360pt, icons beside labels), with an optional menu button and FAB at the top.
///
///     M3ENavigationRail(items: items, selection: $tab, expanded: $railOpen, fab: .init("edit", label: "Compose") {})
public struct M3ENavigationRail: View {
  let items: [M3ENavigationItem]
  @Binding var selection: Int
  @Binding var expanded: Bool
  let showMenuButton: Bool
  let fab: M3ENavigationRailFab?
  let haptics: Bool
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme

  public init(items: [M3ENavigationItem], selection: Binding<Int>, expanded: Binding<Bool> = .constant(false),
              showMenuButton: Bool = true, fab: M3ENavigationRailFab? = nil, haptics: Bool = true,
              overrides: M3EOverrides = M3EOverrides()) {
    self.items = items
    self._selection = selection
    self._expanded = expanded
    self.showMenuButton = showMenuButton
    self.fab = fab
    self.haptics = haptics
    self.overrides = overrides
  }

  public var body: some View {
    let width: CGFloat = expanded ? 220 : 96
    VStack(alignment: expanded ? .leading : .center, spacing: 4) {
      if showMenuButton {
        M3EIconButton(expanded ? "menu_open" : "menu", accessibilityLabel: expanded ? "Collapse" : "Expand",
                      haptics: haptics) { expanded.toggle() }
          .padding(.leading, expanded ? 20 : 0)
      }
      if let fab {
        Group {
          if expanded, let label = fab.label {
            M3EExtendedFab(fab.icon, label: label, size: .baseline, color: .primaryContainer, lowered: true,
                           haptics: haptics, action: fab.action)
          } else {
            M3EFab(fab.icon, color: .primaryContainer, lowered: true, accessibilityLabel: fab.label,
                   haptics: haptics, action: fab.action)
          }
        }
        .padding(.leading, expanded ? 20 : 0)
        .padding(.bottom, 24)
      }
      ForEach(Array(items.enumerated()), id: \.offset) { index, item in
        M3ENavigationItemView(item: item, selected: index == selection, layout: expanded ? .horizontal : .vertical,
                              wide: expanded, haptics: haptics, overrides: overrides, theme: theme) { selection = index }
          .padding(.horizontal, expanded ? 20 : 0)
      }
      Spacer(minLength: 0)
    }
    .padding(.top, 44)
    .frame(width: overrides.height.map { _ in width } ?? width, alignment: expanded ? .leading : .center)
    .frame(maxHeight: .infinity, alignment: .top)
    .background((overrides.containerColor ?? theme.colors.surface).ignoresSafeArea())
    .animation(theme.motion.defaultSpatial.animation, value: expanded)
  }
}

public struct M3ENavigationRailFab {
  public var icon: String
  public var label: String?
  public var action: () -> Void

  public init(_ icon: String, label: String? = nil, action: @escaping () -> Void) {
    self.icon = icon
    self.label = label
    self.action = action
  }
}

// MARK: - Item

struct M3ENavigationItemView: View {
  let item: M3ENavigationItem
  let selected: Bool
  let layout: M3ENavigationItemLayout
  let wide: Bool
  let haptics: Bool
  let overrides: M3EOverrides
  let theme: M3ETheme
  let action: () -> Void

  @State private var pressed = false

  var body: some View {
    let c = theme.colors
    let o = overrides
    let indicator = o.checkedContainerColor ?? c.secondaryContainer
    let iconColor = selected ? (o.checkedContentColor ?? c.onSecondaryContainer) : (o.contentColor ?? c.onSurfaceVariant)
    let labelColor = selected ? (o.checkedContentColor ?? c.secondary) : (o.contentColor ?? c.onSurfaceVariant)
    let iconName = selected ? (item.selectedIcon ?? item.icon) : item.icon
    let icon = M3EBadged(badge: item.badge, theme: theme) {
      M3EIcon(name: iconName, size: o.iconSize ?? 24).foregroundStyle(iconColor).m3eSymbolReplace()
    }

    Button {
      if haptics && !selected { M3EHaptics.tap() }
      action()
    } label: {
      Group {
        if layout == .vertical {
          VStack(spacing: 4) {
            icon
              .frame(width: 56, height: 32)
              .background(Capsule().fill(selected ? indicator : c.onSurface.opacity(pressed ? 0.10 : 0)))
            Text(item.label).m3eFont(o.apply(theme.typography["labelMedium"])).foregroundStyle(labelColor).lineLimit(1)
          }
          .frame(minWidth: 56)
        } else {
          HStack(spacing: 8) {
            icon
            Text(item.label).m3eFont(o.apply(theme.typography[wide ? "labelLarge" : "labelMedium"]))
              .foregroundStyle(selected ? iconColor : labelColor).lineLimit(1).fixedSize()
          }
          .padding(.horizontal, 16)
          .frame(height: wide ? 56 : 40)
          .frame(maxWidth: wide ? .infinity : nil, alignment: .leading)
          .background(Capsule().fill(selected ? indicator : c.onSurface.opacity(pressed ? 0.10 : 0)))
        }
      }
      .frame(minHeight: 48)
      .contentShape(Rectangle())
      .animation(theme.motion.fastSpatial.animation, value: selected)
    }
    .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    .disabled(item.disabled)
    .opacity(item.disabled ? 0.38 : 1)
    .accessibilityLabel(item.label)
    .accessibilityAddTraits(selected ? [.isSelected] : [])
  }
}
