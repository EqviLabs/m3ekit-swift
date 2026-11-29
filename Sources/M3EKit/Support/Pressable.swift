import SwiftUI

/// A rounded rect whose corners can be animated independently (used for shape morphing
/// in buttons, connected button groups and split buttons).
public struct M3ECornerShape: Shape {
  public var topLeading: CGFloat
  public var topTrailing: CGFloat
  public var bottomTrailing: CGFloat
  public var bottomLeading: CGFloat

  public init(topLeading: CGFloat, topTrailing: CGFloat, bottomTrailing: CGFloat, bottomLeading: CGFloat) {
    self.topLeading = topLeading; self.topTrailing = topTrailing
    self.bottomTrailing = bottomTrailing; self.bottomLeading = bottomLeading
  }

  public init(_ r: CGFloat) {
    topLeading = r; topTrailing = r; bottomTrailing = r; bottomLeading = r
  }

  public init(leading: CGFloat, trailing: CGFloat) {
    topLeading = leading; bottomLeading = leading; topTrailing = trailing; bottomTrailing = trailing
  }

  public var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
    get { AnimatablePair(AnimatablePair(topLeading, topTrailing), AnimatablePair(bottomTrailing, bottomLeading)) }
    set {
      topLeading = newValue.first.first
      topTrailing = newValue.first.second
      bottomTrailing = newValue.second.first
      bottomLeading = newValue.second.second
    }
  }

  public func path(in rect: CGRect) -> Path {
    let maxR = min(rect.width, rect.height) / 2
    let tl = min(topLeading, maxR), tr = min(topTrailing, maxR)
    let br = min(bottomTrailing, maxR), bl = min(bottomLeading, maxR)
    var p = Path()
    p.move(to: CGPoint(x: rect.minX + tl, y: rect.minY))
    p.addLine(to: CGPoint(x: rect.maxX - tr, y: rect.minY))
    p.addArc(center: CGPoint(x: rect.maxX - tr, y: rect.minY + tr), radius: tr, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
    p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - br))
    p.addArc(center: CGPoint(x: rect.maxX - br, y: rect.maxY - br), radius: br, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
    p.addLine(to: CGPoint(x: rect.minX + bl, y: rect.maxY))
    p.addArc(center: CGPoint(x: rect.minX + bl, y: rect.maxY - bl), radius: bl, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
    p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + tl))
    p.addArc(center: CGPoint(x: rect.minX + tl, y: rect.minY + tl), radius: tl, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
    p.closeSubpath()
    return p
  }
}

/// Reports press state without SwiftUI's default button dimming.
struct M3EPressReportingStyle: ButtonStyle {
  @Binding var pressed: Bool

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .m3eOnChange(of: configuration.isPressed) { value in pressed = value }
  }
}

/// Visual description of a pressable M3 surface.
struct M3ESurfaceStyle {
  var container: Color
  var content: Color
  var border: Color? = nil
  var borderWidth: CGFloat = 0
  var shadow: CGFloat = 0
}

extension View {
  /// Applies container, border, state layer and shadow for M3 surfaces.
  func m3eSurface<S: Shape>(_ shape: S, style: M3ESurfaceStyle, pressed: Bool, theme: M3ETheme) -> some View {
    self
      .foregroundStyle(style.content)
      .background(
        ZStack {
          shape.fill(style.container)
          M3EStateLayer(shape: shape, color: style.content, pressed: pressed, animation: theme.motion.fastEffects.animation)
          if let border = style.border, style.borderWidth > 0 {
            shape.m3eStrokeBorder(border, lineWidth: style.borderWidth)
          }
        }
        .shadow(color: .black.opacity(style.shadow > 0 ? 0.18 : 0), radius: style.shadow, x: 0, y: style.shadow / 2)
      )
      .contentShape(shape)
  }
}

/// Pressed overlay. Only its opacity is animated: animating the whole surface on `pressed` also
/// animated any layout change landing in the same pass (e.g. a FAB menu growing its frame on tap),
/// which made the container slide away from its content.
private struct M3EStateLayer<S: Shape>: View {
  let shape: S
  let color: Color
  let pressed: Bool
  let animation: Animation

  var body: some View {
    if #available(iOS 17.0, macOS 14.0, *) {
      shape.fill(color).animation(animation) { $0.opacity(pressed ? 0.10 : 0) }
    } else {
      shape.fill(color).opacity(pressed ? 0.10 : 0)
    }
  }
}

extension Shape {
  /// `strokeBorder` for any Shape (insets by half the line width).
  func m3eStrokeBorder(_ color: Color, lineWidth: CGFloat) -> some View {
    self.stroke(color, lineWidth: lineWidth).padding(lineWidth / 2)
  }
}

extension View {
  /// Press "squish" whose animation never leaks into layout changes made in the same pass.
  @ViewBuilder
  func m3ePressScale(_ pressed: Bool, animation: Animation, scale: CGFloat = 0.97) -> some View {
    if #available(iOS 17.0, macOS 14.0, *) {
      self.animation(animation) { $0.scaleEffect(pressed ? scale : 1) }
    } else {
      self.scaleEffect(pressed ? scale : 1)
    }
  }
}
