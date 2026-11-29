// M3 dialogs, bottom sheets, snackbars and tooltips.
import SwiftUI

// MARK: - Dialog

public struct M3EDialogButton {
  public var label: String
  public var role: ButtonRole?
  public var action: () -> Void

  public init(_ label: String, role: ButtonRole? = nil, action: @escaping () -> Void = {}) {
    self.label = label
    self.role = role
    self.action = action
  }
}

extension View {
  /// Presents an M3 basic dialog (icon, headline, supporting text and up to two text buttons).
  ///
  ///     .m3eDialog(isPresented: $confirm, title: "Discard draft?", icon: "delete",
  ///                confirm: .init("Discard", role: .destructive) { discard() }, dismiss: .init("Cancel"))
  public func m3eDialog(isPresented: Binding<Bool>, title: String, text: String? = nil, icon: String? = nil,
                        confirm: M3EDialogButton, dismiss: M3EDialogButton? = nil) -> some View {
    modifier(M3EOverlayModifier(isPresented: isPresented, dismissOnScrim: dismiss != nil) { close in
      M3EDialogCard(title: title, text: text, icon: icon, confirm: confirm, dismiss: dismiss, close: close)
    })
  }
}

private struct M3EDialogCard: View {
  let title: String
  let text: String?
  let icon: String?
  let confirm: M3EDialogButton
  let dismiss: M3EDialogButton?
  let close: () -> Void
  @Environment(\.m3eTheme) private var theme

  var body: some View {
    let c = theme.colors
    VStack(alignment: icon == nil ? .leading : .center, spacing: 16) {
      if let icon { M3EIcon(name: icon, size: 24).foregroundStyle(c.secondary) }
      Text(title).m3eFont(theme.typography["headlineSmall"]).foregroundStyle(c.onSurface)
        .multilineTextAlignment(icon == nil ? .leading : .center)
      if let text {
        Text(text).m3eFont(theme.typography["bodyMedium"]).foregroundStyle(c.onSurfaceVariant)
          #if os(macOS)
          .multilineTextAlignment(icon == nil ? .leading : .center)
          .frame(maxWidth: .infinity, alignment: icon == nil ? .leading : .center)
          #else
          .frame(maxWidth: .infinity, alignment: .leading)
          #endif
      }
      HStack(spacing: 8) {
        Spacer()
        if let dismiss {
          M3EButton(dismiss.label, variant: .text) { dismiss.action(); close() }
            #if os(macOS)
            .keyboardShortcut(.cancelAction)
            #endif
        }
        M3EButton(confirm.label, variant: .text,
                  overrides: confirm.role == .destructive ? .init(contentColor: c.error) : .init()) {
          confirm.action(); close()
        }
      }
      .padding(.top, 8)
    }
    .padding(24)
    #if os(macOS)
    .frame(width: 360)
    #else
    .frame(minWidth: 280, maxWidth: 560)
    .background(RoundedRectangle(cornerRadius: theme.shapes.extraLarge, style: .continuous).fill(c.surfaceContainerHigh))
    .padding(48)
    #endif
    .accessibilityAddTraits(.isModal)
  }
}

/// Shows content above everything on a scrim, with M3 enter/exit motion.
struct M3EOverlayModifier<Overlay: View>: ViewModifier {
  @Binding var isPresented: Bool
  let dismissOnScrim: Bool
  @ViewBuilder let overlay: (_ close: @escaping () -> Void) -> Overlay

  @Environment(\.m3eTheme) private var theme
  @State private var shown = false
  @State private var covering = false

  func body(content: Content) -> some View {
    content
      #if os(iOS)
      .fullScreenCover(isPresented: $covering) { layer.presentationBackground(.clear) }
      .transaction { t in if covering != isPresented { t.disablesAnimations = true } }
      #elseif os(macOS)
      .sheet(isPresented: $covering) {
        overlay { isPresented = false }
          .opacity(shown ? 1 : 0)
          .environment(\.m3eTheme, theme)
          .presentationBackground(theme.colors.surfaceContainerHigh)
      }
      #else
      .sheet(isPresented: $covering) { layer }
      #endif
      .task(id: isPresented) {
        if isPresented {
          open()
        } else if covering {
          await animateClose()
        }
      }
  }

  private var layer: some View {
    ZStack {
      theme.colors.scrim.opacity(shown ? 0.32 : 0).ignoresSafeArea()
        .onTapGesture { if dismissOnScrim { isPresented = false } }
      overlay { isPresented = false }
        .scaleEffect(shown ? 1 : 0.9)
        .opacity(shown ? 1 : 0)
    }
    .environment(\.m3eTheme, theme)
  }

  private func open() {
    var t = Transaction()
    t.disablesAnimations = true
    withTransaction(t) { covering = true }
    DispatchQueue.main.async {
      guard isPresented else { return }
      withAnimation(theme.motion.defaultSpatial.animation) { shown = true }
    }
  }

  @MainActor private func animateClose() async {
    withAnimation(theme.motion.fastEffects.animation) { shown = false }
    do {
      try await Task.sleep(nanoseconds: 200_000_000)
    } catch {
      return
    }
    guard !Task.isCancelled, !isPresented else { return }
    var t = Transaction()
    t.disablesAnimations = true
    withTransaction(t) { covering = false }
  }
}

// MARK: - Bottom sheet

extension View {
  /// Presents content in an M3 modal bottom sheet (drag handle, 28pt top corners, surfaceContainerLow).
  ///
  ///     .m3eBottomSheet(isPresented: $filters, detents: [.medium, .large]) { FilterList() }
  public func m3eBottomSheet<Sheet: View>(isPresented: Binding<Bool>, detents: Set<PresentationDetent> = [.medium, .large],
                                          @ViewBuilder content: @escaping () -> Sheet) -> some View {
    modifier(M3EBottomSheetModifier(isPresented: isPresented, detents: detents, sheet: content))
  }
}

private struct M3EBottomSheetModifier<Sheet: View>: ViewModifier {
  @Binding var isPresented: Bool
  let detents: Set<PresentationDetent>
  @ViewBuilder let sheet: () -> Sheet
  @Environment(\.m3eTheme) private var theme

  func body(content: Content) -> some View {
    content.sheet(isPresented: $isPresented) {
      VStack(spacing: 0) {
        Capsule().fill(theme.colors.onSurfaceVariant.opacity(0.4)).frame(width: 32, height: 4).padding(.vertical, 22)
        sheet().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
      }
      .environment(\.m3eTheme, theme)
      .presentationDetents(detents)
      .presentationDragIndicator(.hidden)
      .presentationBackground(theme.colors.surfaceContainerLow)
      .presentationCornerRadius(28)
    }
  }
}

// MARK: - Snackbar

/// What a snackbar shows. Set it to show one; it clears itself after `duration`.
public struct M3ESnackbarData: Equatable {
  public var message: String
  public var actionLabel: String?
  public var showsClose: Bool
  public var duration: TimeInterval
  let id = UUID()

  public init(_ message: String, actionLabel: String? = nil, showsClose: Bool = false, duration: TimeInterval = 4) {
    self.message = message
    self.actionLabel = actionLabel
    self.showsClose = showsClose
    self.duration = duration
  }
}

extension View {
  /// Shows M3 snackbars at the bottom of this view. Put it near the root.
  ///
  ///     .m3eSnackbar($snack) { undo() }     // then: snack = .init("Archived", actionLabel: "Undo")
  public func m3eSnackbar(_ data: Binding<M3ESnackbarData?>, onAction: @escaping () -> Void = {}) -> some View {
    modifier(M3ESnackbarModifier(data: data, onAction: onAction))
  }
}

private struct M3ESnackbarModifier: ViewModifier {
  @Binding var data: M3ESnackbarData?
  let onAction: () -> Void
  @Environment(\.m3eTheme) private var theme

  func body(content: Content) -> some View {
    content.overlay(alignment: .bottom) {
      if let d = data {
        let c = theme.colors
        HStack(spacing: 8) {
          Text(d.message).m3eFont(theme.typography["bodyMedium"]).foregroundStyle(c.inverseOnSurface)
            .frame(maxWidth: .infinity, alignment: .leading)
          if let label = d.actionLabel {
            M3EButton(label, variant: .text, overrides: .init(contentColor: c.inversePrimary)) {
              onAction(); data = nil
            }
          }
          if d.showsClose {
            M3EIconButton("close", accessibilityLabel: "Dismiss", overrides: .init(contentColor: c.inverseOnSurface)) { data = nil }
          }
        }
        .padding(.leading, 16)
        .padding(.trailing, d.actionLabel != nil || d.showsClose ? 4 : 16)
        .frame(minHeight: 48)
        .background(RoundedRectangle(cornerRadius: theme.shapes.extraSmall).fill(c.inverseSurface)
          .shadow(color: .black.opacity(0.2), radius: 3, y: 2))
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .id(d.id)
        .task(id: d.id) {
          try? await Task.sleep(nanoseconds: UInt64(d.duration * 1_000_000_000))
          if data?.id == d.id { data = nil }
        }
        .accessibilityAddTraits(.updatesFrequently)
      }
    }
    .animation(theme.motion.defaultSpatial.animation, value: data)
  }
}

// MARK: - Tooltip

extension View {
  /// M3 plain tooltip: shown above the view on long press (and on hover on macOS).
  public func m3eTooltip(_ text: String) -> some View {
    modifier(M3ETooltipModifier(text: text))
  }
}

private struct M3ETooltipModifier: ViewModifier {
  let text: String
  @Environment(\.m3eTheme) private var theme
  @State private var shown = false

  func body(content: Content) -> some View {
    content
      .overlay(alignment: .top) {
        if shown {
          Text(text)
            .m3eFont(theme.typography["bodySmall"])
            .foregroundStyle(theme.colors.inverseOnSurface)
            .padding(.horizontal, 8)
            .frame(minHeight: 24)
            .background(RoundedRectangle(cornerRadius: theme.shapes.extraSmall).fill(theme.colors.inverseSurface))
            .fixedSize()
            .alignmentGuide(.top) { d in d.height + 4 }
            .transition(.opacity.combined(with: .scale(scale: 0.8, anchor: .bottom)))
            .allowsHitTesting(false)
        }
      }
      .simultaneousGesture(LongPressGesture(minimumDuration: 0.5).onEnded { _ in show() })
      #if os(macOS)
      .onHover { hovering in withAnimation(theme.motion.fastEffects.animation) { shown = hovering } }
      #endif
      .accessibilityHint(text)
  }

  private func show() {
    withAnimation(theme.motion.fastEffects.animation) { shown = true }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
      withAnimation(theme.motion.fastEffects.animation) { shown = false }
    }
  }
}
