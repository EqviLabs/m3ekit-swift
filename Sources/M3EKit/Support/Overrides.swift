import SwiftUI

/// Escape hatch from the M3 tokens: any field you set wins over the theme and the size tokens.
///
///     M3EButton("Brand", overrides: .init(containerColor: .orange, cornerRadius: 6, pressedCornerRadius: 18)) {}
public struct M3EOverrides: Equatable {
  public var containerColor: Color?
  public var contentColor: Color?
  public var checkedContainerColor: Color?
  public var checkedContentColor: Color?
  public var borderColor: Color?
  public var borderWidth: CGFloat?
  /// Resting corner radius.
  public var cornerRadius: CGFloat?
  /// Corner radius while pressed (shape morph target).
  public var pressedCornerRadius: CGFloat?
  /// Corner radius while checked / selected.
  public var checkedCornerRadius: CGFloat?
  /// Container height.
  public var height: CGFloat?
  public var paddingHorizontal: CGFloat?
  public var iconSize: CGFloat?
  public var iconSpacing: CGFloat?
  public var fontSize: CGFloat?
  public var fontWeight: Font.Weight?
  public var fontFamily: String?
  public var letterSpacing: CGFloat?
  /// Shadow radius.
  public var elevation: CGFloat?
  /// Spacing between items (groups, menus, split buttons).
  public var gap: CGFloat?

  public init(
    containerColor: Color? = nil, contentColor: Color? = nil,
    checkedContainerColor: Color? = nil, checkedContentColor: Color? = nil,
    borderColor: Color? = nil, borderWidth: CGFloat? = nil,
    cornerRadius: CGFloat? = nil, pressedCornerRadius: CGFloat? = nil, checkedCornerRadius: CGFloat? = nil,
    height: CGFloat? = nil, paddingHorizontal: CGFloat? = nil,
    iconSize: CGFloat? = nil, iconSpacing: CGFloat? = nil,
    fontSize: CGFloat? = nil, fontWeight: Font.Weight? = nil, fontFamily: String? = nil, letterSpacing: CGFloat? = nil,
    elevation: CGFloat? = nil, gap: CGFloat? = nil
  ) {
    self.containerColor = containerColor
    self.contentColor = contentColor
    self.checkedContainerColor = checkedContainerColor
    self.checkedContentColor = checkedContentColor
    self.borderColor = borderColor
    self.borderWidth = borderWidth
    self.cornerRadius = cornerRadius
    self.pressedCornerRadius = pressedCornerRadius
    self.checkedCornerRadius = checkedCornerRadius
    self.height = height
    self.paddingHorizontal = paddingHorizontal
    self.iconSize = iconSize
    self.iconSpacing = iconSpacing
    self.fontSize = fontSize
    self.fontWeight = fontWeight
    self.fontFamily = fontFamily
    self.letterSpacing = letterSpacing
    self.elevation = elevation
    self.gap = gap
  }

  /// Applies the color/border/elevation overrides to a resolved surface style.
  func apply(_ s: M3ESurfaceStyle, checked: Bool = false) -> M3ESurfaceStyle {
    var out = s
    if checked, let c = checkedContainerColor { out.container = c } else if let c = containerColor { out.container = c }
    if checked, let c = checkedContentColor { out.content = c } else if let c = contentColor { out.content = c }
    if let c = borderColor { out.border = c; if out.borderWidth == 0 { out.borderWidth = 1 } }
    if let w = borderWidth { out.borderWidth = w; if out.border == nil { out.border = out.content } }
    if let e = elevation { out.shadow = e }
    return out
  }

  func apply(_ t: M3ETextStyle) -> M3ETextStyle {
    var out = t
    if let v = fontSize { out.fontSize = v }
    if let v = fontWeight { out.fontWeight = v }
    if let v = fontFamily { out.fontFamily = v }
    if let v = letterSpacing { out.letterSpacing = v }
    return out
  }

  /// Resting / pressed / checked radii, falling back to the token values.
  func radius(rest: CGFloat, pressed: CGFloat, checked: CGFloat?, isPressed: Bool, isChecked: Bool) -> CGFloat {
    if isPressed {
      if let p = pressedCornerRadius { return p }
      if let r = cornerRadius { return min(pressed, r) }
      return pressed
    }
    if isChecked, let c = checked { return checkedCornerRadius ?? c }
    return cornerRadius ?? rest
  }
}
