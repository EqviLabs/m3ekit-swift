// SwiftUI port of the M3 tabs (Tab.kt, TabRow.kt): primary and secondary.
import SwiftUI

public struct M3ETabItem: Equatable {
  public var label: String
  public var icon: String?
  public var badge: String?

  /// - badge: `""` for a small dot, any text (e.g. `"3"`) for a large badge.
  public init(_ label: String, icon: String? = nil, badge: String? = nil) {
    self.label = label
    self.icon = icon
    self.badge = badge
  }
}

public enum M3ETabsVariant: String, CaseIterable, Sendable {
  /// Top-level destinations; a short indicator under the content.
  case primary
  /// Sub-sections; a full-width indicator.
  case secondary
}

/// M3 tab row with an indicator that springs between tabs.
///
///     M3ETabs(items: [.init("Flights", icon: "flight"), .init("Trips")], selection: $tab)
public struct M3ETabs: View {
  let items: [M3ETabItem]
  @Binding var selection: Int
  let variant: M3ETabsVariant
  let scrollable: Bool
  let haptics: Bool
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme
  @Namespace private var ns

  /// - scrollable: tabs keep their natural width and scroll; otherwise they share the width.
  public init(items: [M3ETabItem], selection: Binding<Int>, variant: M3ETabsVariant = .primary,
              scrollable: Bool = false, haptics: Bool = true, overrides: M3EOverrides = M3EOverrides()) {
    self.items = items
    self._selection = selection
    self.variant = variant
    self.scrollable = scrollable
    self.haptics = haptics
    self.overrides = overrides
  }

  public var body: some View {
    let row = HStack(spacing: 0) {
      ForEach(Array(items.enumerated()), id: \.offset) { index, item in
        tab(index, item)
      }
    }
    VStack(spacing: 0) {
      if scrollable {
        ScrollView(.horizontal, showsIndicators: false) { row.padding(.horizontal, 52 - 16) }
      } else {
        row
      }
      Rectangle().fill(theme.colors.surfaceContainerHighest).frame(height: 1)
    }
    .background(overrides.containerColor ?? theme.colors.surface)
  }

  @ViewBuilder
  private func tab(_ index: Int, _ item: M3ETabItem) -> some View {
    let c = theme.colors
    let selected = index == selection
    let primary = variant == .primary
    let tint = selected ? (overrides.checkedContentColor ?? (primary ? c.primary : c.onSurface)) : (overrides.contentColor ?? c.onSurfaceVariant)
    let stacked = primary && item.icon != nil && !item.label.isEmpty
    let text = overrides.apply(theme.typography["titleSmall"])

    Button {
      if haptics && !selected { M3EHaptics.tap() }
      selection = index
    } label: {
      let content = Group {
        if stacked {
          VStack(spacing: 2) {
            M3EBadged(badge: item.badge, theme: theme) { M3EIcon(name: item.icon!, size: 24) }
            Text(item.label).m3eFont(text).lineLimit(1)
          }
        } else {
          HStack(spacing: 8) {
            if let icon = item.icon { M3EIcon(name: icon, size: 24) }
            if !item.label.isEmpty {
              Text(item.label).m3eFont(text).lineLimit(1)
              // Text-only tabs carry the badge inline after the label.
              if item.icon == nil, let badge = item.badge { M3EBadge(badge) }
            }
          }
        }
      }
      .foregroundStyle(tint)
      .fixedSize()

      VStack(spacing: 0) {
        Spacer(minLength: 0)
        content.padding(.horizontal, 16)
        Spacer(minLength: 0)
        ZStack {
          if selected {
            if primary {
              // Primary: as wide as the content, 3pt, rounded top corners.
              content.hidden().frame(height: 0)
                .overlay(alignment: .bottom) {
                  M3ECornerShape(topLeading: 3, topTrailing: 3, bottomTrailing: 0, bottomLeading: 0)
                    .fill(overrides.checkedContainerColor ?? c.primary)
                    .frame(height: 3)
                    .matchedGeometryEffect(id: "indicator", in: ns)
                }
            } else {
              Rectangle().fill(overrides.checkedContainerColor ?? c.primary).frame(height: 2)
                .matchedGeometryEffect(id: "indicator", in: ns)
            }
          }
        }
        .frame(height: primary ? 3 : 2)
      }
      .frame(height: overrides.height ?? (stacked ? 64 : 48))
      .frame(maxWidth: scrollable ? nil : .infinity)
      .contentShape(Rectangle())
    }
    .buttonStyle(M3ETabStyle(color: tint))
    .animation(theme.motion.defaultSpatial.animation, value: selection)
    .accessibilityAddTraits(selected ? [.isSelected] : [])
  }
}

private struct M3ETabStyle: ButtonStyle {
  let color: Color
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.background(color.opacity(configuration.isPressed ? 0.10 : 0))
  }
}

// MARK: - Badge

/// M3 badge. `nil` = none, `""` = small 6pt dot, text = large badge (e.g. `"3"`, `"999+"`).
public struct M3EBadge: View {
  let text: String
  @Environment(\.m3eTheme) private var theme

  public init(_ text: String = "") { self.text = text }

  public var body: some View {
    if text.isEmpty {
      Circle().fill(theme.colors.error).frame(width: 6, height: 6)
    } else {
      Text(text)
        .m3eFont(theme.typography["labelSmall"])
        .foregroundStyle(theme.colors.onError)
        .padding(.horizontal, 4)
        .frame(minWidth: 16, minHeight: 16)
        .background(Capsule().fill(theme.colors.error))
        .fixedSize()
    }
  }
}

/// Places a badge on the top-trailing corner of content.
struct M3EBadged<Content: View>: View {
  let badge: String?
  let theme: M3ETheme
  @ViewBuilder let content: () -> Content

  var body: some View {
    content().overlay(alignment: .topTrailing) {
      if let badge {
        M3EBadge(badge)
          .alignmentGuide(.top) { d in badge.isEmpty ? d.height / 2 : d.height - 4 }
          .alignmentGuide(.trailing) { d in badge.isEmpty ? d.width / 2 : 12 }
      }
    }
  }
}

extension View {
  /// Adds an M3 badge to the top-trailing corner. `nil` = none, `""` = dot, text = large badge.
  public func m3eBadge(_ badge: String?) -> some View {
    M3EBadgeHost(badge: badge) { self }
  }
}

private struct M3EBadgeHost<Content: View>: View {
  let badge: String?
  @ViewBuilder let content: () -> Content
  @Environment(\.m3eTheme) private var theme
  var body: some View { M3EBadged(badge: badge, theme: theme, content: content) }
}
