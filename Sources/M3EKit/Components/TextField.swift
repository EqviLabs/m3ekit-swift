// M3 text fields (filled, outlined) and the search bar.
import SwiftUI

public enum M3ETextFieldVariant: String, CaseIterable, Sendable {
  case filled, outlined
}

/// M3 text field with a floating label, supporting/error text, icons and a character counter.
///
///     M3ETextField("Email", text: $email, leadingIcon: "mail")
///     M3ETextField("Password", text: $pw, variant: .outlined, error: pw.count < 8 ? "Too short" : nil, secure: true)
public struct M3ETextField: View {
  let label: String
  @Binding var text: String
  let variant: M3ETextFieldVariant
  let placeholder: String?
  let supportingText: String?
  let error: String?
  let leadingIcon: String?
  let trailingIcon: String?
  let onTrailingIconPress: (() -> Void)?
  let secure: Bool
  let maxLength: Int?
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @FocusState private var focused: Bool

  public init(_ label: String, text: Binding<String>, variant: M3ETextFieldVariant = .filled, placeholder: String? = nil,
              supportingText: String? = nil, error: String? = nil, leadingIcon: String? = nil, trailingIcon: String? = nil,
              onTrailingIconPress: (() -> Void)? = nil, secure: Bool = false, maxLength: Int? = nil,
              overrides: M3EOverrides = M3EOverrides()) {
    self.label = label
    self._text = text
    self.variant = variant
    self.placeholder = placeholder
    self.supportingText = supportingText
    self.error = error
    self.leadingIcon = leadingIcon
    self.trailingIcon = trailingIcon
    self.onTrailingIconPress = onTrailingIconPress
    self.secure = secure
    self.maxLength = maxLength
    self.overrides = overrides
  }

  public var body: some View {
    let c = theme.colors
    let hasError = error != nil
    let floated = focused || !text.isEmpty
    let accent = hasError ? c.error : (overrides.checkedContainerColor ?? c.primary)
    let labelColor = hasError ? c.error : (focused ? accent : c.onSurfaceVariant)
    let filled = variant == .filled
    let radius = overrides.cornerRadius ?? (filled ? theme.shapes.extraSmall : theme.shapes.extraSmall)
    let bodyStyle = overrides.apply(theme.typography["bodyLarge"])

    VStack(alignment: .leading, spacing: 4) {
      HStack(spacing: 12) {
        if let leadingIcon { M3EIcon(name: leadingIcon, size: 24).foregroundStyle(c.onSurfaceVariant) }
        ZStack(alignment: .leading) {
          Text(label)
            .m3eFont(floated ? theme.typography["bodySmall"] : bodyStyle)
            .foregroundStyle(labelColor)
            .padding(.horizontal, !filled && floated ? 4 : 0)
            .background(!filled && floated ? (overrides.containerColor ?? c.surface) : .clear)
            .offset(y: floated ? (filled ? -16 : -28) : 0)
            .allowsHitTesting(false)
          Group {
            if secure {
              SecureField("", text: $text, prompt: placeholderText)
            } else {
              TextField("", text: $text, prompt: placeholderText)
            }
          }
          .textFieldStyle(.plain) // no AppKit bezel on macOS
          .focused($focused)
          .m3eFont(bodyStyle)
          .foregroundStyle(overrides.contentColor ?? c.onSurface)
          .tint(accent)
          .offset(y: filled && floated ? 8 : 0)
          .opacity(floated ? 1 : 0.011)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        if hasError && trailingIcon == nil {
          M3EIcon(name: "error", size: 24).foregroundStyle(c.error)
        } else if let trailingIcon {
          Button { onTrailingIconPress?() } label: {
            M3EIcon(name: trailingIcon, size: 24).foregroundStyle(hasError ? c.error : c.onSurfaceVariant)
          }
          .buttonStyle(.plain)
          .disabled(onTrailingIconPress == nil)
        }
      }
      .padding(.horizontal, 16)
      .frame(minHeight: overrides.height ?? 56)
      .background(
        ZStack(alignment: .bottom) {
          if filled {
            M3ECornerShape(topLeading: radius, topTrailing: radius, bottomTrailing: 0, bottomLeading: 0)
              .fill(overrides.containerColor ?? c.surfaceContainerHighest)
            Rectangle().fill(focused || hasError ? accent : c.onSurfaceVariant).frame(height: focused ? 2 : 1)
          } else {
            M3ECornerShape(radius).m3eStrokeBorder(focused || hasError ? accent : (overrides.borderColor ?? c.outline),
                                                    lineWidth: focused ? 2 : 1)
          }
        }
      )
      .contentShape(Rectangle())
      .onTapGesture { focused = true }

      if error != nil || supportingText != nil || maxLength != nil {
        HStack {
          if let msg = error ?? supportingText {
            Text(msg).m3eFont(theme.typography["bodySmall"]).foregroundStyle(hasError ? c.error : c.onSurfaceVariant)
          }
          Spacer(minLength: 8)
          if let maxLength {
            Text("\(text.count)/\(maxLength)").m3eFont(theme.typography["bodySmall"]).foregroundStyle(c.onSurfaceVariant)
          }
        }
        .padding(.horizontal, 16)
      }
    }
    .opacity(isEnabled ? 1 : 0.38)
    .animation(theme.motion.fastEffects.animation, value: floated)
    .animation(theme.motion.fastEffects.animation, value: focused)
    .m3eOnChange(of: text) { new in
      if let maxLength, new.count > maxLength { text = String(new.prefix(maxLength)) }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(label)
    .accessibilityHint(error ?? supportingText ?? "")
  }

  private var placeholderText: Text? {
    placeholder.map { Text($0).foregroundColor(theme.colors.onSurfaceVariant) }
  }
}

/// M3 search bar: a full-round 56pt field with a leading search icon and optional trailing actions.
///
///     M3ESearchBar(text: $query, placeholder: "Search mail", trailing: [.init("mic") { dictate() }])
public struct M3ESearchBar: View {
  @Binding var text: String
  let placeholder: String
  let leadingIcon: String
  let onLeadingPress: (() -> Void)?
  let trailing: [M3EToolbarItem]
  let onSubmit: () -> Void
  let overrides: M3EOverrides

  @Environment(\.m3eTheme) private var theme
  @FocusState private var focused: Bool

  public init(text: Binding<String>, placeholder: String = "Search", leadingIcon: String = "search",
              onLeadingPress: (() -> Void)? = nil, trailing: [M3EToolbarItem] = [], onSubmit: @escaping () -> Void = {},
              overrides: M3EOverrides = M3EOverrides()) {
    self._text = text
    self.placeholder = placeholder
    self.leadingIcon = leadingIcon
    self.onLeadingPress = onLeadingPress
    self.trailing = trailing
    self.onSubmit = onSubmit
    self.overrides = overrides
  }

  public var body: some View {
    let c = theme.colors
    HStack(spacing: 4) {
      Button {
        if let onLeadingPress { onLeadingPress() } else { focused = true }
      } label: {
        M3EIcon(name: leadingIcon, size: 24).foregroundStyle(c.onSurface).frame(width: 48, height: 48)
      }
      .buttonStyle(.plain)
      TextField("", text: $text, prompt: Text(placeholder).foregroundColor(c.onSurfaceVariant))
        .textFieldStyle(.plain) // no AppKit bezel on macOS
        .focused($focused)
        .m3eFont(overrides.apply(theme.typography["bodyLarge"]))
        .foregroundStyle(c.onSurface)
        .tint(c.primary)
        .submitLabel(.search)
        .onSubmit(onSubmit)
      if !text.isEmpty {
        M3EIconButton("close", accessibilityLabel: "Clear", overrides: .init(contentColor: c.onSurfaceVariant)) { text = "" }
      }
      ForEach(Array(trailing.enumerated()), id: \.offset) { _, item in
        M3EIconButton(item.icon, accessibilityLabel: item.label, overrides: .init(contentColor: c.onSurfaceVariant),
                      action: item.action)
      }
    }
    .padding(.horizontal, 4)
    .frame(height: overrides.height ?? 56)
    .background(Capsule().fill(overrides.containerColor ?? c.surfaceContainerHigh))
  }
}
