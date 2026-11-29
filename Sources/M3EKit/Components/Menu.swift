// M3 Expressive menu (Menu.kt / MenuDefaults.kt): a popup list anchored to a trigger.
// iOS: presented in a window-level overlay so it is never clipped and has no popover arrow.
// macOS / visionOS: presented in a popover.
import SwiftUI
#if os(iOS)
import UIKit
#endif

public struct M3EMenuItem {
  public var label: String
  public var icon: String?
  public var trailingIcon: String?
  public var trailingText: String?
  public var supportingText: String?
  public var checked: Bool
  public var destructive: Bool
  /// Draw a divider above this item.
  public var dividerBefore: Bool
  public var disabled: Bool
  public var action: () -> Void

  public init(_ label: String, icon: String? = nil, trailingIcon: String? = nil, trailingText: String? = nil,
              supportingText: String? = nil, checked: Bool = false, destructive: Bool = false,
              dividerBefore: Bool = false, disabled: Bool = false, action: @escaping () -> Void) {
    self.label = label
    self.icon = icon
    self.trailingIcon = trailingIcon
    self.trailingText = trailingText
    self.supportingText = supportingText
    self.checked = checked
    self.destructive = destructive
    self.dividerBefore = dividerBefore
    self.disabled = disabled
    self.action = action
  }
}

extension View {
  /// Shows an M3 Expressive menu anchored to this view while `isPresented` is true.
  ///
  ///     Text("Options").onTapGesture { open = true }
  ///       .m3eMenu(isPresented: $open, items: [.init("Edit", icon: "edit") { edit() }])
  public func m3eMenu(isPresented: Binding<Bool>, items: [M3EMenuItem],
                      overrides: M3EOverrides = M3EOverrides()) -> some View {
    modifier(M3EMenuModifier(isPresented: isPresented, items: items, overrides: overrides))
  }
}

// MARK: - Panel

final class M3EMenuState: ObservableObject {
  @Published var shown: Bool
  init(shown: Bool) { self.shown = shown }
}

struct M3EMenuPanel: View {
  let items: [M3EMenuItem]
  let theme: M3ETheme
  let overrides: M3EOverrides
  let anchorPoint: UnitPoint
  /// In a popover the system draws the container; the panel only draws its rows.
  let chromeless: Bool
  @ObservedObject var state: M3EMenuState
  let onSelect: (Int) -> Void

  var body: some View {
    let c = theme.colors
    let o = overrides
    let text = o.apply(theme.typography["bodyLarge"])
    let support = theme.typography["bodySmall"]
    let radius = o.cornerRadius ?? 16
    let itemHeight = o.height ?? 48
    let content = o.contentColor ?? c.onSurface

    let list = VStack(alignment: .leading, spacing: 0) {
      ForEach(Array(items.enumerated()), id: \.offset) { index, item in
        if item.dividerBefore && index > 0 {
          Rectangle().fill(c.outlineVariant).frame(height: 1).padding(.vertical, 4).padding(.horizontal, 12)
        }
        let tint = item.destructive ? c.error : content
        Button {
          onSelect(index)
        } label: {
          HStack(spacing: 12) {
            if let icon = item.icon {
              M3EIcon(name: icon, size: o.iconSize ?? 24)
                .foregroundStyle(item.destructive ? c.error : (item.checked ? c.onTertiaryContainer : c.onSurfaceVariant))
            }
            VStack(alignment: .leading, spacing: 0) {
              Text(item.label).m3eFont(text).lineLimit(1)
              if let s = item.supportingText {
                Text(s).m3eFont(support).foregroundStyle(c.onSurfaceVariant).lineLimit(1)
              }
            }
            Spacer(minLength: 16)
            if let t = item.trailingText {
              Text(t).m3eFont(theme.typography["labelLarge"]).foregroundStyle(c.onSurfaceVariant)
            }
            if item.checked {
              M3EIcon(name: "check", size: 20).foregroundStyle(c.onTertiaryContainer)
            } else if let ti = item.trailingIcon {
              M3EIcon(name: ti, size: 20).foregroundStyle(c.onSurfaceVariant)
            }
          }
          .foregroundStyle(item.checked ? c.onTertiaryContainer : tint)
          .padding(.horizontal, o.paddingHorizontal ?? 12)
          .frame(minHeight: itemHeight)
          .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
              .fill(item.checked ? (o.checkedContainerColor ?? c.tertiaryContainer) : .clear)
              .padding(.horizontal, 4)
          )
          .contentShape(Rectangle())
          .opacity(item.disabled ? 0.38 : 1)
        }
        .buttonStyle(M3EMenuRowStyle(highlight: content))
        .disabled(item.disabled)
      }
    }
    .padding(.vertical, 8)
    .frame(minWidth: 112, maxWidth: 280)
    .fixedSize()

    if chromeless {
      list
    } else {
      list
        .background(
          RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(o.containerColor ?? c.surfaceContainer)
            .shadow(color: .black.opacity(0.18), radius: o.elevation ?? 6, y: 3)
        )
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .scaleEffect(state.shown ? 1 : 0.8, anchor: anchorPoint)
        .opacity(state.shown ? 1 : 0)
    }
  }
}

private struct M3EMenuRowStyle: ButtonStyle {
  let highlight: Color
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.background(highlight.opacity(configuration.isPressed ? 0.10 : 0).padding(.horizontal, 4))
  }
}

// MARK: - Presentation

#if os(iOS)
/// Holds the UIView the menu anchors to.
final class M3EAnchorBox {
  weak var view: UIView?
}

private struct M3EAnchorRepresentable: UIViewRepresentable {
  let box: M3EAnchorBox
  func makeUIView(context: Context) -> UIView {
    let v = UIView()
    v.isUserInteractionEnabled = false
    v.backgroundColor = .clear
    box.view = v
    return v
  }
  func updateUIView(_ uiView: UIView, context: Context) { box.view = uiView }
}

/// Shows one menu at a time above all app content.
final class M3EMenuPresenter {
  static let shared = M3EMenuPresenter()

  private var container: UIView?
  private var host: UIHostingController<AnyView>?
  private var onDismiss: (() -> Void)?
  private var state = M3EMenuState(shown: false)

  func present(from anchor: UIView, items: [M3EMenuItem], theme: M3ETheme, overrides: M3EOverrides,
               onDismiss: @escaping () -> Void) {
    dismiss(animated: false)
    guard let window = anchor.window else { onDismiss(); return }
    self.onDismiss = onDismiss
    let state = M3EMenuState(shown: false)
    self.state = state

    let anchorFrame = anchor.convert(anchor.bounds, to: window)
    let alignTrailing = anchorFrame.midX > window.bounds.midX

    // Measure the panel first to decide where it fits.
    let measure = UIHostingController(rootView: AnyView(
      M3EMenuPanel(items: items, theme: theme, overrides: overrides, anchorPoint: .top, chromeless: false,
                   state: M3EMenuState(shown: true), onSelect: { _ in })
    ))
    let size = measure.sizeThatFits(in: CGSize(width: 320, height: window.bounds.height))
    let safe = window.bounds.inset(by: window.safeAreaInsets).insetBy(dx: 8, dy: 8)
    let below = anchorFrame.maxY + 4 + size.height <= safe.maxY
    var x = alignTrailing ? anchorFrame.maxX - size.width : anchorFrame.minX
    x = min(max(x, safe.minX), safe.maxX - size.width)
    let y = below ? anchorFrame.maxY + 4 : max(safe.minY, anchorFrame.minY - 4 - size.height)
    let anchorPoint: UnitPoint = below ? (alignTrailing ? .topTrailing : .topLeading) : (alignTrailing ? .bottomTrailing : .bottomLeading)

    let backdrop = UIControl(frame: window.bounds)
    backdrop.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    backdrop.addTarget(self, action: #selector(backdropTapped), for: .touchUpInside)

    let panel = M3EMenuPanel(items: items, theme: theme, overrides: overrides, anchorPoint: anchorPoint,
                             chromeless: false, state: state) { [weak self] index in
      items[index].action()
      self?.dismiss(animated: true)
    }
    let host = UIHostingController(rootView: AnyView(
      panel.environment(\.colorScheme, theme.dark ? .dark : .light).environment(\.m3eTheme, theme)
    ))
    host.view.backgroundColor = .clear
    host.view.frame = CGRect(x: x, y: y, width: size.width, height: size.height)
    backdrop.addSubview(host.view)
    window.addSubview(backdrop)
    container = backdrop
    self.host = host

    DispatchQueue.main.async {
      withAnimation(theme.motion.fastSpatial.animation) { state.shown = true }
    }
  }

  @objc private func backdropTapped() {
    dismiss(animated: true)
  }

  func dismiss(animated: Bool) {
    guard let container else { return }
    let callback = onDismiss
    onDismiss = nil
    self.container = nil
    host = nil
    if animated {
      withAnimation(.easeIn(duration: 0.12)) { state.shown = false }
      container.isUserInteractionEnabled = false
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { container.removeFromSuperview() }
    } else {
      container.removeFromSuperview()
    }
    callback?()
  }
}
#endif

struct M3EMenuModifier: ViewModifier {
  @Binding var isPresented: Bool
  let items: [M3EMenuItem]
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme

  #if os(iOS)
  @State private var anchor = M3EAnchorBox()

  func body(content: Content) -> some View {
    content
      .background(M3EAnchorRepresentable(box: anchor))
      .onAppear { if isPresented { DispatchQueue.main.async(execute: present) } }
      .m3eOnChange(of: isPresented) { show in
        if show { present() } else { M3EMenuPresenter.shared.dismiss(animated: true) }
      }
  }

  private func present() {
    guard let view = anchor.view else { isPresented = false; return }
    let binding = $isPresented
    M3EMenuPresenter.shared.present(from: view, items: items, theme: theme, overrides: overrides,
                                    onDismiss: { if binding.wrappedValue { binding.wrappedValue = false } })
  }
  #else
  func body(content: Content) -> some View {
    content.popover(isPresented: $isPresented, arrowEdge: .bottom) {
      M3EMenuPanel(items: items, theme: theme, overrides: overrides, anchorPoint: .top, chromeless: true,
                   state: M3EMenuState(shown: true)) { index in
        items[index].action()
        isPresented = false
      }
      .presentationBackground(overrides.containerColor ?? theme.colors.surfaceContainer)
      .environment(\.m3eTheme, theme)
    }
  }
  #endif
}

// MARK: - Trigger

/// An icon button that opens an M3 Expressive menu (three-dot by default).
///
///     M3EMenu(items: [
///       .init("Edit", icon: "edit", trailingText: "⌘E") { edit() },
///       .init("Delete", icon: "delete", destructive: true, dividerBefore: true) { delete() },
///     ])
public struct M3EMenu: View {
  let items: [M3EMenuItem]
  let icon: String
  let size: M3EButtonSize
  let variant: M3EIconButtonVariant
  let accessibilityLabel: String
  let haptics: Bool
  let overrides: M3EOverrides
  let menuOverrides: M3EOverrides

  @State private var open = false

  public init(items: [M3EMenuItem], icon: String = "more_vert", size: M3EButtonSize = .small,
              variant: M3EIconButtonVariant = .standard, accessibilityLabel: String = "More options",
              haptics: Bool = true, overrides: M3EOverrides = M3EOverrides(),
              menuOverrides: M3EOverrides = M3EOverrides()) {
    self.items = items
    self.icon = icon
    self.size = size
    self.variant = variant
    self.accessibilityLabel = accessibilityLabel
    self.haptics = haptics
    self.overrides = overrides
    self.menuOverrides = menuOverrides
  }

  public var body: some View {
    M3EIconButton(icon, size: size, variant: variant, accessibilityLabel: accessibilityLabel, haptics: haptics,
                  overrides: overrides) { open = true }
      .m3eMenu(isPresented: $open, items: items, overrides: menuOverrides)
  }
}
