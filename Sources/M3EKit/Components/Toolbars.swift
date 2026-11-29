// SwiftUI ports of the M3 Expressive floating and docked toolbars (FloatingToolbar.kt,
// FlexibleBottomAppBar) and the top app bars (AppBar.kt: small, center-aligned, medium/large flexible).
import SwiftUI

public struct M3EToolbarItem {
  public var icon: String
  public var label: String?
  public var checked: Bool?
  public var disabled: Bool
  public var action: () -> Void

  /// - label: accessibility label (and tooltip text).
  /// - checked: makes it a toggle item (filled when checked).
  public init(_ icon: String, label: String? = nil, checked: Bool? = nil, disabled: Bool = false,
              action: @escaping () -> Void) {
    self.icon = icon
    self.label = label
    self.checked = checked
    self.disabled = disabled
    self.action = action
  }
}

public enum M3EToolbarColors: String, CaseIterable, Sendable {
  /// surfaceContainer container.
  case standard
  /// primaryContainer container, for emphasis.
  case vibrant
}

// MARK: - Floating toolbar

/// M3 Expressive floating toolbar: a pill of actions that floats above content, optionally with
/// a FAB beside it. Collapse it (e.g. while scrolling down) to show only the FAB.
///
///     M3EFloatingToolbar(items: [.init("format_bold") {}, .init("format_italic") {}],
///                        fab: .init("add") {}, expanded: !scrollingDown)
public struct M3EFloatingToolbar: View {
  let items: [M3EToolbarItem]
  let fab: M3EToolbarItem?
  let expanded: Bool
  let vertical: Bool
  let colors: M3EToolbarColors
  let haptics: Bool
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme

  public init(items: [M3EToolbarItem], fab: M3EToolbarItem? = nil, expanded: Bool = true, vertical: Bool = false,
              colors: M3EToolbarColors = .standard, haptics: Bool = true, overrides: M3EOverrides = M3EOverrides()) {
    self.items = items
    self.fab = fab
    self.expanded = expanded
    self.vertical = vertical
    self.colors = colors
    self.haptics = haptics
    self.overrides = overrides
  }

  public var body: some View {
    let c = theme.colors
    let container = overrides.containerColor ?? (colors == .vibrant ? c.primaryContainer : c.surfaceContainer)
    let content = overrides.contentColor ?? (colors == .vibrant ? c.onPrimaryContainer : c.onSurfaceVariant)
    let bar = M3EToolbarButtons(items: items, vertical: vertical, content: content, colors: colors, haptics: haptics,
                                theme: theme, gap: overrides.gap ?? 4)
      .padding(8)
      .background(Capsule().fill(container).shadow(color: .black.opacity(0.18), radius: overrides.elevation ?? 3, y: 2))
      .scaleEffect(expanded ? 1 : 0.6, anchor: vertical ? .bottom : .trailing)
      .opacity(expanded ? 1 : 0)
      .allowsHitTesting(expanded)
      .accessibilityHidden(!expanded)

    let stack = Group {
      if vertical {
        VStack(spacing: 8) {
          if expanded || fab == nil { bar }
          fabView
        }
      } else {
        HStack(spacing: 8) {
          if expanded || fab == nil { bar }
          fabView
        }
      }
    }
    stack.animation(theme.motion.defaultSpatial.animation, value: expanded)
  }

  @ViewBuilder
  private var fabView: some View {
    if let fab {
      M3EFab(fab.icon, color: colors == .vibrant ? .primary : .primaryContainer, accessibilityLabel: fab.label,
             haptics: haptics, action: fab.action)
    }
  }
}

// MARK: - Docked toolbar

/// M3 Expressive docked toolbar: full width at the bottom of the screen (replaces the bottom app bar).
///
///     M3EDockedToolbar(items: [.init("archive") {}, .init("delete") {}], fab: .init("edit") {})
public struct M3EDockedToolbar: View {
  let items: [M3EToolbarItem]
  let fab: M3EToolbarItem?
  let colors: M3EToolbarColors
  let haptics: Bool
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme

  public init(items: [M3EToolbarItem], fab: M3EToolbarItem? = nil, colors: M3EToolbarColors = .standard,
              haptics: Bool = true, overrides: M3EOverrides = M3EOverrides()) {
    self.items = items
    self.fab = fab
    self.colors = colors
    self.haptics = haptics
    self.overrides = overrides
  }

  public var body: some View {
    let c = theme.colors
    let container = overrides.containerColor ?? (colors == .vibrant ? c.primaryContainer : c.surfaceContainer)
    let content = overrides.contentColor ?? (colors == .vibrant ? c.onPrimaryContainer : c.onSurfaceVariant)
    HStack(spacing: 0) {
      ForEach(Array(items.enumerated()), id: \.offset) { _, item in
        M3EToolbarButton(item: item, content: content, colors: colors, haptics: haptics, theme: theme)
          .frame(maxWidth: .infinity)
      }
      if let fab {
        M3EFab(fab.icon, color: colors == .vibrant ? .primary : .primaryContainer, lowered: true,
               accessibilityLabel: fab.label, haptics: haptics, action: fab.action)
          .padding(.leading, 8)
      }
    }
    .padding(.horizontal, 16)
    .frame(height: overrides.height ?? 64)
    .background(container.ignoresSafeArea(edges: .bottom))
  }
}

// MARK: - Shared buttons

private struct M3EToolbarButtons: View {
  let items: [M3EToolbarItem]
  let vertical: Bool
  let content: Color
  let colors: M3EToolbarColors
  let haptics: Bool
  let theme: M3ETheme
  let gap: CGFloat

  var body: some View {
    let list = ForEach(Array(items.enumerated()), id: \.offset) { _, item in
      M3EToolbarButton(item: item, content: content, colors: colors, haptics: haptics, theme: theme)
    }
    if vertical { VStack(spacing: gap) { list } } else { HStack(spacing: gap) { list } }
  }
}

private struct M3EToolbarButton: View {
  let item: M3EToolbarItem
  let content: Color
  let colors: M3EToolbarColors
  let haptics: Bool
  let theme: M3ETheme

  var body: some View {
    let checked = item.checked == true
    let o = M3EOverrides(
      containerColor: .clear, contentColor: content,
      checkedContainerColor: colors == .vibrant ? theme.colors.surfaceContainer : theme.colors.secondaryContainer,
      checkedContentColor: colors == .vibrant ? theme.colors.onSurface : theme.colors.onSecondaryContainer
    )
    if item.checked != nil {
      M3EIconToggleButton(item.icon, isOn: .init(get: { checked }, set: { _ in item.action() }), variant: .filled,
                          accessibilityLabel: item.label, haptics: haptics, overrides: o)
        .disabled(item.disabled)
    } else {
      M3EIconButton(item.icon, accessibilityLabel: item.label, haptics: haptics, overrides: o, action: item.action)
        .disabled(item.disabled)
    }
  }
}

// MARK: - Top app bar

public enum M3ETopAppBarVariant: String, CaseIterable, Sendable {
  /// 64pt, title at the leading edge.
  case small
  /// 64pt, title centered.
  case centerAligned
  /// Flexible: 112pt expanded (headline title) → 64pt collapsed.
  case medium
  /// Flexible: 152pt expanded (display title) → 64pt collapsed.
  case large
}

/// M3 Expressive top app bar. Drive `collapsedFraction` (0 = expanded, 1 = collapsed) from your
/// scroll offset to collapse medium / large bars; any variant switches to its scrolled color when > 0.
///
///     M3ETopAppBar("Inbox", variant: .large, navigationIcon: .init("arrow_back") { back() },
///                  actions: [.init("search") {}], collapsedFraction: min(offset / 88, 1))
public struct M3ETopAppBar: View {
  let title: String
  let subtitle: String?
  let variant: M3ETopAppBarVariant
  let navigationIcon: M3EToolbarItem?
  let actions: [M3EToolbarItem]
  let collapsedFraction: Double
  let haptics: Bool
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme

  public init(_ title: String, subtitle: String? = nil, variant: M3ETopAppBarVariant = .small,
              navigationIcon: M3EToolbarItem? = nil, actions: [M3EToolbarItem] = [], collapsedFraction: Double = 0,
              haptics: Bool = true, overrides: M3EOverrides = M3EOverrides()) {
    self.title = title
    self.subtitle = subtitle
    self.variant = variant
    self.navigationIcon = navigationIcon
    self.actions = actions
    self.collapsedFraction = collapsedFraction
    self.haptics = haptics
    self.overrides = overrides
  }

  /// Height difference a flexible bar collapses through (for mapping scroll offsets).
  public static func collapseDistance(_ variant: M3ETopAppBarVariant) -> CGFloat {
    switch variant {
    case .medium: return 112 - 64
    case .large: return 152 - 64
    default: return 0
    }
  }

  public var body: some View {
    let c = theme.colors
    let f = CGFloat(min(max(collapsedFraction, 0), 1))
    let flexible = variant == .medium || variant == .large
    let expandedHeight: CGFloat = variant == .large ? 152 : 112
    let height = flexible ? expandedHeight - (expandedHeight - 64) * f : 64
    let container = overrides.containerColor ?? (collapsedFraction > 0 ? c.surfaceContainer : c.surface)
    let content = overrides.contentColor ?? c.onSurface
    let smallTitle = overrides.apply(theme.typography["titleLarge"])
    let bigTitle = overrides.apply(theme.typography[variant == .large ? "displaySmall" : "headlineMedium"])
    let actionColor = c.onSurfaceVariant
    let iconOverrides = M3EOverrides(contentColor: actionColor)

    ZStack(alignment: .top) {
      HStack(spacing: 0) {
        if let nav = navigationIcon {
          M3EIconButton(nav.icon, accessibilityLabel: nav.label ?? "Back", haptics: haptics,
                        overrides: M3EOverrides(contentColor: content), action: nav.action)
        }
        if !flexible || f > 0.5 {
          titleBlock(smallTitle, subtitleRole: "labelMedium", centered: variant == .centerAligned)
            .opacity(flexible ? Double((f - 0.5) * 2) : 1)
            .frame(maxWidth: .infinity, alignment: variant == .centerAligned ? .center : .leading)
            .padding(.leading, navigationIcon == nil ? 12 : 4)
        } else {
          Spacer()
        }
        HStack(spacing: 0) {
          ForEach(Array(actions.enumerated()), id: \.offset) { _, a in
            M3EIconButton(a.icon, accessibilityLabel: a.label, haptics: haptics, overrides: iconOverrides, action: a.action)
              .disabled(a.disabled)
          }
        }
      }
      .padding(.horizontal, 4)
      .frame(height: 64)

      if flexible {
        titleBlock(bigTitle, subtitleRole: variant == .large ? "titleMedium" : "labelLarge", centered: false)
          .padding(.horizontal, 16)
          .frame(maxWidth: .infinity, alignment: .leading)
          .frame(height: height, alignment: .bottom)
          .padding(.bottom, variant == .large ? 28 : 20)
          .opacity(Double(max(0, 1 - f * 2)))
          .allowsHitTesting(false)
      }
    }
    .foregroundStyle(content)
    .frame(height: height, alignment: .top)
    .clipped()
    .background(container.ignoresSafeArea(edges: .top))
    .animation(theme.motion.fastEffects.animation, value: collapsedFraction > 0)
    .accessibilityElement(children: .contain)
    .accessibilityAddTraits(.isHeader)
  }

  private func titleBlock(_ style: M3ETextStyle, subtitleRole: String, centered: Bool) -> some View {
    VStack(alignment: centered ? .center : .leading, spacing: 0) {
      Text(title).m3eFont(style).lineLimit(1)
      if let subtitle {
        Text(subtitle).m3eFont(theme.typography[subtitleRole]).foregroundStyle(theme.colors.onSurfaceVariant).lineLimit(1)
      }
    }
  }
}
