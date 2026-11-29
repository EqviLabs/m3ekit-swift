// SwiftUI port of the M3 Expressive Slider / RangeSlider (Slider.kt, SliderDefaults, SliderTokens).
import SwiftUI

/// Track sizes from the M3 Expressive slider spec (XS…XL).
public enum M3ESliderSize: String, CaseIterable, Sendable {
  case extraSmall, small, medium, large, extraLarge

  /// (track height, handle height, track corner radius, inset icon size)
  var metrics: (track: CGFloat, handle: CGFloat, radius: CGFloat, icon: CGFloat) {
    switch self {
    case .extraSmall: return (16, 44, 8, 0)
    case .small: return (24, 44, 8, 0)
    case .medium: return (40, 52, 12, 24)
    case .large: return (56, 68, 16, 24)
    case .extraLarge: return (96, 108, 28, 32)
    }
  }
}

/// M3 Expressive slider: a bar handle that narrows while dragged, a gap around it, stop
/// indicators, optional inset icon and value label.
///
///     M3ESlider(value: $volume)
///     M3ESlider(value: $brightness, size: .medium, icon: "light_mode")
///     M3ESlider(value: $temp, in: -5...5, step: 1, centered: true)
public struct M3ESlider: View {
  @Binding var value: Double
  let range: ClosedRange<Double>
  let step: Double?
  let size: M3ESliderSize
  let centered: Bool
  let icon: String?
  let showValueLabel: Bool
  let valueLabel: (Double) -> String
  let haptics: Bool
  let accessibilityLabel: String?
  let overrides: M3EOverrides
  let onEditingChanged: (Bool) -> Void

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var dragging = false

  /// - Parameters:
  ///   - step: snaps to multiples of `step` and draws stop indicators. Nil = continuous.
  ///   - centered: the active track grows from the middle of the range (e.g. for -x…+x values).
  ///   - icon: an icon inside the active track (medium size and up).
  ///   - showValueLabel: shows a bubble with the value while dragging.
  public init(value: Binding<Double>, in range: ClosedRange<Double> = 0...1, step: Double? = nil,
              size: M3ESliderSize = .extraSmall, centered: Bool = false, icon: String? = nil,
              showValueLabel: Bool = false, valueLabel: @escaping (Double) -> String = { String(format: "%.0f", $0) },
              haptics: Bool = true, accessibilityLabel: String? = nil, overrides: M3EOverrides = M3EOverrides(),
              onEditingChanged: @escaping (Bool) -> Void = { _ in }) {
    self._value = value
    self.range = range
    self.step = step
    self.size = size
    self.centered = centered
    self.icon = icon
    self.showValueLabel = showValueLabel
    self.valueLabel = valueLabel
    self.haptics = haptics
    self.accessibilityLabel = accessibilityLabel
    self.overrides = overrides
    self.onEditingChanged = onEditingChanged
  }

  private func fraction(_ v: Double) -> Double {
    range.upperBound == range.lowerBound ? 0 : (v - range.lowerBound) / (range.upperBound - range.lowerBound)
  }

  public var body: some View {
    let m = size.metrics
    let trackHeight = overrides.height ?? m.track
    GeometryReader { geo in
      let width = geo.size.width
      let f = min(max(fraction(value), 0), 1)
      let x = M3ESliderTrack.handleX(f, width: width)
      ZStack(alignment: .topLeading) {
        M3ESliderTrack(width: width, trackHeight: trackHeight, radius: overrides.cornerRadius ?? m.radius,
                       start: centered ? fraction(min(max(0, range.lowerBound), range.upperBound)) : 0, end: f,
                       handles: [f], dragging: dragging, steps: stepFractions, overrides: overrides, theme: theme)
        if let icon, m.icon > 0 {
          M3EIcon(name: icon, size: m.icon)
            .foregroundStyle(f > 0.15 ? theme.colors.onPrimary : theme.colors.onSecondaryContainer)
            .position(x: f > 0.15 ? 8 + m.icon / 2 + 4 : x + 6 + 8 + m.icon / 2, y: m.handle / 2)
            .allowsHitTesting(false)
        }
        M3ESliderHandle(height: m.handle, dragging: dragging, color: overrides.checkedContainerColor ?? theme.colors.primary)
          .position(x: x, y: m.handle / 2)
        if showValueLabel && dragging {
          M3ESliderValueLabel(text: valueLabel(value), theme: theme)
            .position(x: x, y: -28)
            .transition(.scale(scale: 0.5, anchor: .bottom).combined(with: .opacity))
        }
      }
      .frame(height: m.handle)
      .contentShape(Rectangle())
      .gesture(DragGesture(minimumDistance: 0)
        .onChanged { g in
          if !dragging {
            dragging = true
            onEditingChanged(true)
          }
          set(M3ESliderTrack.fraction(atX: g.location.x, width: width))
        }
        .onEnded { _ in
          dragging = false
          onEditingChanged(false)
        })
    }
    .frame(height: m.handle)
    .frame(minWidth: 48)
    .opacity(isEnabled ? 1 : 0.38)
    .animation(theme.motion.fastSpatial.animation, value: dragging)
    .accessibilityElement()
    .accessibilityLabel(accessibilityLabel ?? "")
    .accessibilityValue(valueLabel(value))
    .accessibilityAdjustableAction { direction in
      let delta = step ?? (range.upperBound - range.lowerBound) / 20
      set(fraction(value + (direction == .increment ? delta : -delta)))
    }
  }

  private var stepFractions: [Double] {
    guard let step, step > 0 else { return [] }
    let count = Int(((range.upperBound - range.lowerBound) / step).rounded())
    guard count > 0, count <= 100 else { return [] }
    return (0...count).map { Double($0) / Double(count) }
  }

  private func set(_ f: Double) {
    var v = range.lowerBound + min(max(f, 0), 1) * (range.upperBound - range.lowerBound)
    if let step, step > 0 { v = range.lowerBound + ((v - range.lowerBound) / step).rounded() * step }
    v = min(max(v, range.lowerBound), range.upperBound)
    if v != value {
      if haptics && step != nil { M3EHaptics.tap() }
      value = v
    }
  }
}

/// M3 Expressive range slider: two handles selecting a sub-range.
///
///     M3ERangeSlider(lower: $min, upper: $max, in: 0...100, step: 5)
public struct M3ERangeSlider: View {
  @Binding var lower: Double
  @Binding var upper: Double
  let range: ClosedRange<Double>
  let step: Double?
  let size: M3ESliderSize
  let haptics: Bool
  let overrides: M3EOverrides
  let onEditingChanged: (Bool) -> Void

  @Environment(\.m3eTheme) private var theme
  @Environment(\.isEnabled) private var isEnabled
  @State private var active: Int?

  public init(lower: Binding<Double>, upper: Binding<Double>, in range: ClosedRange<Double> = 0...1,
              step: Double? = nil, size: M3ESliderSize = .extraSmall, haptics: Bool = true,
              overrides: M3EOverrides = M3EOverrides(), onEditingChanged: @escaping (Bool) -> Void = { _ in }) {
    self._lower = lower
    self._upper = upper
    self.range = range
    self.step = step
    self.size = size
    self.haptics = haptics
    self.overrides = overrides
    self.onEditingChanged = onEditingChanged
  }

  private func fraction(_ v: Double) -> Double {
    range.upperBound == range.lowerBound ? 0 : min(max((v - range.lowerBound) / (range.upperBound - range.lowerBound), 0), 1)
  }

  private func snap(_ f: Double) -> Double {
    var v = range.lowerBound + min(max(f, 0), 1) * (range.upperBound - range.lowerBound)
    if let step, step > 0 { v = range.lowerBound + ((v - range.lowerBound) / step).rounded() * step }
    return min(max(v, range.lowerBound), range.upperBound)
  }

  public var body: some View {
    let m = size.metrics
    GeometryReader { geo in
      let width = geo.size.width
      let a = fraction(lower), b = fraction(upper)
      ZStack(alignment: .topLeading) {
        M3ESliderTrack(width: width, trackHeight: overrides.height ?? m.track, radius: overrides.cornerRadius ?? m.radius,
                       start: a, end: b, handles: [a, b], dragging: active != nil, steps: [], overrides: overrides, theme: theme)
        ForEach([0, 1], id: \.self) { i in
          M3ESliderHandle(height: m.handle, dragging: active == i, color: overrides.checkedContainerColor ?? theme.colors.primary)
            .position(x: M3ESliderTrack.handleX(i == 0 ? a : b, width: width), y: m.handle / 2)
        }
      }
      .frame(height: m.handle)
      .contentShape(Rectangle())
      .gesture(DragGesture(minimumDistance: 0)
        .onChanged { g in
          let f = M3ESliderTrack.fraction(atX: g.location.x, width: width)
          if active == nil {
            active = abs(f - a) <= abs(f - b) ? 0 : 1
            onEditingChanged(true)
          }
          let v = snap(f)
          if active == 0 { if v != lower { lower = min(v, upper); if haptics && step != nil { M3EHaptics.tap() } } }
          else if v != upper { upper = max(v, lower); if haptics && step != nil { M3EHaptics.tap() } }
        }
        .onEnded { _ in
          active = nil
          onEditingChanged(false)
        })
    }
    .frame(height: m.handle)
    .opacity(isEnabled ? 1 : 0.38)
    .animation(theme.motion.fastSpatial.animation, value: active)
  }
}

// MARK: - Parts

/// Draws the active / inactive track segments with gaps around the handles, plus stop dots.
struct M3ESliderTrack: View {
  static let handleGap: CGFloat = 6
  static let edgeInset: CGFloat = 2

  let width: CGFloat
  let trackHeight: CGFloat
  let radius: CGFloat
  let start: Double
  let end: Double
  let handles: [Double]
  let dragging: Bool
  let steps: [Double]
  let overrides: M3EOverrides
  let theme: M3ETheme

  static func handleX(_ f: Double, width: CGFloat) -> CGFloat {
    edgeInset + CGFloat(f) * max(width - 2 * edgeInset, 0)
  }

  static func fraction(atX x: CGFloat, width: CGFloat) -> Double {
    Double((x - edgeInset) / max(width - 2 * edgeInset, 1))
  }

  var body: some View {
    let active = overrides.checkedContainerColor ?? theme.colors.primary
    let inactive = overrides.containerColor ?? theme.colors.secondaryContainer
    let onActive = theme.colors.onPrimary
    let onInactive = theme.colors.onSecondaryContainer
    let handleXs = handles.map { Self.handleX($0, width: width) }.sorted()
    let gap = Self.handleGap + (dragging ? 1 : 2)
    let lo = Self.handleX(min(start, end), width: width), hi = Self.handleX(max(start, end), width: width)
    let outer = min(radius, trackHeight / 2)
    let inner: CGFloat = 2
    let steps = self.steps

    return Canvas { ctx, size in
      let y = (size.height - trackHeight) / 2
      // Spans of track between the handle gaps.
      var cuts: [CGFloat] = [0]
      for hx in handleXs { cuts.append(hx - gap); cuts.append(hx + gap) }
      cuts.append(width)
      var i = 0
      while i + 1 < cuts.count {
        let s = max(cuts[i], 0), e = min(cuts[i + 1], width)
        let first = i == 0, last = i + 2 >= cuts.count
        if e - s > 0.5 {
          let shape = M3ECornerShape(leading: first ? outer : inner, trailing: last ? outer : inner)
          let rect = CGRect(x: s, y: y, width: e - s, height: trackHeight)
          ctx.fill(shape.path(in: rect), with: .color(inactive))
          let aS = max(s, lo), aE = min(e, hi)
          if aE - aS > 0.5 {
            // Clip the active color to the span's rounded shape.
            var clipped = ctx
            clipped.clip(to: shape.path(in: rect))
            clipped.fill(Path(CGRect(x: aS, y: y, width: aE - aS, height: trackHeight)), with: .color(active))
          }
        }
        i += 2
      }
      // Stop indicators (skipped next to a handle).
      for f in steps {
        let sx = min(max(Self.handleX(f, width: width), outer), width - outer)
        if handleXs.contains(where: { abs($0 - sx) < gap + 4 }) { continue }
        let dot = CGRect(x: sx - 2, y: size.height / 2 - 2, width: 4, height: 4)
        ctx.fill(Path(ellipseIn: dot), with: .color(sx >= lo && sx <= hi ? onActive : onInactive))
      }
    }
    .allowsHitTesting(false)
  }
}

/// The M3E bar handle: 4 wide, 2 while dragged.
struct M3ESliderHandle: View {
  let height: CGFloat
  let dragging: Bool
  let color: Color

  var body: some View {
    Capsule()
      .fill(color)
      .frame(width: dragging ? 2 : 4, height: height)
      .frame(width: 24, height: height)
      .contentShape(Rectangle())
  }
}

struct M3ESliderValueLabel: View {
  let text: String
  let theme: M3ETheme

  var body: some View {
    Text(text)
      .m3eFont(theme.typography["labelLarge"])
      .foregroundStyle(theme.colors.inverseOnSurface)
      .padding(.horizontal, 16)
      .frame(minWidth: 48, minHeight: 44)
      .background(Capsule().fill(theme.colors.inverseSurface))
      .fixedSize()
  }
}
