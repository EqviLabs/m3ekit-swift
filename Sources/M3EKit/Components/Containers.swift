// M3 cards, list items and dividers.
import SwiftUI

// MARK: - Card

public enum M3ECardVariant: String, CaseIterable, Sendable {
  case elevated, filled, outlined
}

/// M3 card: a container for your own content. Tappable when `action` is set.
///
///     M3ECard(variant: .filled) { Text("Hello").padding(16) }
///     M3ECard(action: { open() }) { row }
public struct M3ECard<Content: View>: View {
  let variant: M3ECardVariant
  let overrides: M3EOverrides
  let action: (() -> Void)?
  let content: Content

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var pressed = false

  public init(variant: M3ECardVariant = .elevated, overrides: M3EOverrides = M3EOverrides(),
              action: (() -> Void)? = nil, @ViewBuilder content: () -> Content) {
    self.variant = variant
    self.overrides = overrides
    self.action = action
    self.content = content()
  }

  public var body: some View {
    let c = theme.colors
    let o = overrides
    let shape = M3ECornerShape(o.cornerRadius ?? theme.shapes.medium)
    let container = o.containerColor ?? {
      switch variant {
      case .elevated: return c.surfaceContainerLow
      case .filled: return c.surfaceContainerHighest
      case .outlined: return c.surface
      }
    }()
    let style = M3ESurfaceStyle(container: container, content: o.contentColor ?? c.onSurface,
                                border: variant == .outlined ? (o.borderColor ?? c.outlineVariant) : nil,
                                borderWidth: variant == .outlined ? (o.borderWidth ?? 1) : 0,
                                shadow: variant == .elevated ? (o.elevation ?? 1) : (o.elevation ?? 0))
    let body = content
      .frame(maxWidth: .infinity, alignment: .leading)
      .m3eSurface(shape, style: style, pressed: pressed, theme: theme)
      .clipShape(shape)
      .opacity(isEnabled ? 1 : 0.38)
    if let action {
      Button {
        action()
      } label: { body }
        .buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    } else {
      body
    }
  }
}

// MARK: - List item

/// M3 list item (one, two or three lines).
///
///     M3EListItem("Wi-Fi", supporting: "Home network", leadingIcon: "wifi", trailingText: "On") { openWifi() }
///     M3EListItem("Notifications", leading: { avatar }, trailing: { M3ESwitch(isOn: $on) })
public struct M3EListItem<Leading: View, Trailing: View>: View {
  let headline: String
  let supporting: String?
  let overline: String?
  let supportingLines: Int
  let overrides: M3EOverrides
  let action: (() -> Void)?
  let leading: Leading
  let trailing: Trailing

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var pressed = false

  public init(_ headline: String, supporting: String? = nil, overline: String? = nil, supportingLines: Int = 1,
              overrides: M3EOverrides = M3EOverrides(), action: (() -> Void)? = nil,
              @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
    self.headline = headline
    self.supporting = supporting
    self.overline = overline
    self.supportingLines = supportingLines
    self.overrides = overrides
    self.action = action
    self.leading = leading()
    self.trailing = trailing()
  }

  public var body: some View {
    let c = theme.colors
    let lines = 1 + (supporting != nil ? supportingLines : 0) + (overline != nil ? 1 : 0)
    let minHeight: CGFloat = lines >= 3 ? 88 : (lines == 2 ? 72 : 56)
    let row = HStack(alignment: lines >= 3 ? .top : .center, spacing: 16) {
      leading.foregroundStyle(c.onSurfaceVariant)
      VStack(alignment: .leading, spacing: 0) {
        if let overline {
          Text(overline).m3eFont(theme.typography["labelSmall"]).foregroundStyle(c.onSurfaceVariant)
        }
        Text(headline).m3eFont(overrides.apply(theme.typography["bodyLarge"])).foregroundStyle(overrides.contentColor ?? c.onSurface)
        if let supporting {
          Text(supporting).m3eFont(theme.typography["bodyMedium"]).foregroundStyle(c.onSurfaceVariant)
            .lineLimit(supportingLines)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      trailing.foregroundStyle(c.onSurfaceVariant)
    }
    .padding(.horizontal, overrides.paddingHorizontal ?? 16)
    .padding(.vertical, lines >= 3 ? 12 : 8)
    .frame(minHeight: overrides.height ?? minHeight)
    .background((overrides.containerColor ?? .clear).overlay(c.onSurface.opacity(pressed ? 0.10 : 0)))
    .contentShape(Rectangle())
    .opacity(isEnabled ? 1 : 0.38)

    if let action {
      Button(action: action) { row }.buttonStyle(M3EPressReportingStyle(pressed: $pressed))
    } else {
      row
    }
  }
}

extension M3EListItem where Leading == M3EListIcon, Trailing == M3EListTrailing {
  /// List item with an optional leading icon and trailing icon or text.
  public init(_ headline: String, supporting: String? = nil, overline: String? = nil, supportingLines: Int = 1,
              leadingIcon: String? = nil, trailingIcon: String? = nil, trailingText: String? = nil,
              overrides: M3EOverrides = M3EOverrides(), action: (() -> Void)? = nil) {
    self.init(headline, supporting: supporting, overline: overline, supportingLines: supportingLines,
              overrides: overrides, action: action,
              leading: { M3EListIcon(name: leadingIcon) },
              trailing: { M3EListTrailing(icon: trailingIcon, text: trailingText) })
  }
}

/// Default leading slot: a 24pt icon (or nothing).
public struct M3EListIcon: View {
  let name: String?
  public var body: some View {
    if let name { M3EIcon(name: name, size: 24) }
  }
}

/// Default trailing slot: supporting text and/or a 24pt icon.
public struct M3EListTrailing: View {
  let icon: String?
  let text: String?
  @Environment(\.m3eTheme) private var theme
  public var body: some View {
    HStack(spacing: 8) {
      if let text { Text(text).m3eFont(theme.typography["labelSmall"]) }
      if let icon { M3EIcon(name: icon, size: 24) }
    }
  }
}

// MARK: - Divider

/// M3 divider (1pt, outlineVariant). `inset` indents the leading edge (e.g. 16 or 56 in lists).
public struct M3EDivider: View {
  let vertical: Bool
  let inset: CGFloat
  @Environment(\.m3eTheme) private var theme

  public init(vertical: Bool = false, inset: CGFloat = 0) {
    self.vertical = vertical
    self.inset = inset
  }

  public var body: some View {
    if vertical {
      Rectangle().fill(theme.colors.outlineVariant).frame(width: 1).padding(.top, inset)
    } else {
      Rectangle().fill(theme.colors.outlineVariant).frame(height: 1).padding(.leading, inset)
    }
  }
}
