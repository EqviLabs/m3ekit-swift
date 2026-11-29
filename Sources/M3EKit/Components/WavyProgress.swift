// SwiftUI port of androidx.compose.material3 LinearWavyProgressIndicator / CircularWavyProgressIndicator.
import SwiftUI

private enum WavyTokens {
  static let linearAmplitude: Double = 3
  static let linearDeterminateWavelength: Double = 40
  static let linearIndeterminateWavelength: Double = 20
  static let circularAmplitude: Double = 1.6
  static let circularWavelength: Double = 15
  static let stopSize: Double = 4
  static let amplitudeDuration: Double = 0.5 // MotionTokens.DurationLong2
  static let progressDuration: Double = 0.5
}

/// Tracks the eased transitions that Compose drives with Animatables.
private final class WavyAnimationState: ObservableObject {
  /// True once nothing moves (static determinate bar): the timeline pauses until the inputs change.
  @Published var idle = false
  var start = Date()
  var progressFrom: Double = 0
  var progressTo: Double = 0
  var progressStart = Date.distantPast
  var ampFrom: Double = 0
  var ampTo: Double = 0
  var ampStart = Date.distantPast

  private var initialized = false

  func update(progress: Double, amplitude: Double, now: Date) {
    // First frame shows the given values as-is; only later changes animate.
    if !initialized {
      initialized = true
      progressFrom = progress; progressTo = progress
      ampFrom = amplitude; ampTo = amplitude
      return
    }
    if progress != progressTo {
      progressFrom = currentProgress(now)
      progressTo = progress
      progressStart = now
    }
    if amplitude != ampTo {
      ampFrom = currentAmplitude(now)
      ampTo = amplitude
      ampStart = now
    }
  }

  func isTransitioning(_ now: Date) -> Bool {
    now.timeIntervalSince(progressStart) < WavyTokens.progressDuration
      || now.timeIntervalSince(ampStart) < WavyTokens.amplitudeDuration
  }

  func currentProgress(_ now: Date) -> Double {
    let f = min(1, now.timeIntervalSince(progressStart) / WavyTokens.progressDuration)
    return progressFrom + (progressTo - progressFrom) * f
  }

  func currentAmplitude(_ now: Date) -> Double {
    let f = min(1, now.timeIntervalSince(ampStart) / WavyTokens.amplitudeDuration)
    // Increasing uses standard easing; decreasing uses emphasized-accelerate.
    let eased = ampTo > ampFrom ? CubicBezier.standard(f) : CubicBezier.emphasizedAccelerate(f)
    return ampFrom + (ampTo - ampFrom) * eased
  }
}

/// Shared configuration for the wavy progress indicators.
struct M3EWavyConfig {
  var circular: Bool
  var progress: Double?
  var color: Color?
  var trackColor: Color?
  var amplitude: Double?
  var wavelength: Double?
  var waveSpeed: Double?
  var thickness: Double
  var trackThickness: Double
  var gapSize: Double
  var showStopIndicator: Bool
  var flat: Bool
}

/// M3 Expressive linear wavy progress indicator.
///
///     M3ELinearWavyProgressIndicator(progress: 0.6)
///     M3ELinearWavyProgressIndicator()            // indeterminate
public struct M3ELinearWavyProgressIndicator: View {
  let config: M3EWavyConfig

  /// - Parameters:
  ///   - progress: 0...1 for determinate, nil for indeterminate.
  ///   - amplitude: wave amplitude multiplier 0...1. Nil = M3 default (flat near 0% and 100%).
  ///   - wavelength: in points. Nil = token (40 determinate, 20 indeterminate).
  ///   - waveSpeed: points per second. Nil = one wavelength per second; 0 = still.
  ///   - flat: classic (non-wavy) M3 progress bar.
  public init(progress: Double? = nil, color: Color? = nil, trackColor: Color? = nil, amplitude: Double? = nil,
              wavelength: Double? = nil, waveSpeed: Double? = nil, thickness: Double = 4, trackThickness: Double = 4,
              gapSize: Double = 4, showStopIndicator: Bool = true, flat: Bool = false) {
    config = M3EWavyConfig(circular: false, progress: progress, color: color, trackColor: trackColor,
                           amplitude: amplitude, wavelength: wavelength, waveSpeed: waveSpeed, thickness: thickness,
                           trackThickness: trackThickness, gapSize: gapSize, showStopIndicator: showStopIndicator, flat: flat)
  }

  public var body: some View {
    M3EWavyProgress(config: config)
      .frame(height: max(config.thickness, config.trackThickness) + (config.flat ? 0 : 2 * WavyTokens.linearAmplitude))
      .frame(minWidth: 40, maxWidth: .infinity)
  }
}

/// M3 Expressive circular wavy progress indicator.
///
///     M3ECircularWavyProgressIndicator(progress: 0.6)
public struct M3ECircularWavyProgressIndicator: View {
  let config: M3EWavyConfig
  let size: CGFloat

  /// - Parameters:
  ///   - progress: 0...1 for determinate, nil for indeterminate.
  ///   - size: diameter (the M3 default is 48).
  public init(progress: Double? = nil, size: CGFloat = 48, color: Color? = nil, trackColor: Color? = nil,
              amplitude: Double? = nil, wavelength: Double? = nil, waveSpeed: Double? = nil, thickness: Double = 4,
              trackThickness: Double = 4, gapSize: Double = 4, flat: Bool = false) {
    self.size = size
    config = M3EWavyConfig(circular: true, progress: progress, color: color, trackColor: trackColor,
                           amplitude: amplitude, wavelength: wavelength, waveSpeed: waveSpeed, thickness: thickness,
                           trackThickness: trackThickness, gapSize: gapSize, showStopIndicator: false, flat: flat)
  }

  public var body: some View {
    M3EWavyProgress(config: config).frame(width: size, height: size)
  }
}

struct M3EWavyProgress: View {
  let config: M3EWavyConfig
  @StateObject private var anim = WavyAnimationState()
  @Environment(\.m3eTheme) private var theme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  private var props: WavyProps { WavyProps(config) }
  private var determinate: Bool { config.progress != nil }

  private func targetAmplitude(_ p: Double) -> Double {
    if config.flat { return 0 }
    if let a = config.amplitude { return a }
    if !determinate { return 1 }
    return (p <= 0.1 || p >= 0.95) ? 0 : 1
  }

  var body: some View {
    let color = config.color ?? theme.colors.primary
    let track = config.trackColor ?? theme.colors.secondaryContainer
    M3EAnimationGate { paused in
      TimelineView(.animation(minimumInterval: m3eAnimationInterval, paused: paused || anim.idle)) { timeline in
        Canvas { ctx, size in
          let now = timeline.date
          let p = min(max(config.progress ?? 0, 0), 1)
          anim.update(progress: p, amplitude: targetAmplitude(p), now: now)
          let t = now.timeIntervalSince(anim.start)
          if config.circular {
            drawCircular(ctx, size: size, t: t, now: now, color: color, track: track)
          } else {
            drawLinear(ctx, size: size, t: t, now: now, color: color, track: track)
          }
          // A determinate bar with no wave motion and no running transition looks the same every frame.
          let still = determinate && !anim.isTransitioning(now)
            && (anim.currentAmplitude(now) == 0 || props.waveSpeed == 0 || reduceMotion)
          if still && !anim.idle { DispatchQueue.main.async { anim.idle = true } }
        }
      }
    }
    .m3eOnChange(of: WavyInputs(config)) { _ in anim.idle = false }
    .accessibilityElement()
    .accessibilityLabel("Progress")
    .accessibilityValue(config.progress.map { "\(Int(min(max($0, 0), 1) * 100)) percent" } ?? "In progress")
  }

  // MARK: Linear

  private func drawLinear(_ ctx: GraphicsContext, size: CGSize, t: Double, now: Date, color: Color, track: Color) {
    let stroke = props.thickness
    let trackStroke = props.trackThickness
    let wavelength = props.wavelength > 0 ? props.wavelength :
      (determinate ? WavyTokens.linearDeterminateWavelength : WavyTokens.linearIndeterminateWavelength)
    let speed = props.waveSpeed >= 0 ? (props.waveSpeed == 0 ? 0 : props.waveSpeed) : wavelength
    let amp = anim.currentAmplitude(now) * min(WavyTokens.linearAmplitude, max(0, size.height / 2 - stroke / 2))
    let phase = reduceMotion ? 0 : (t * speed).truncatingRemainder(dividingBy: wavelength)
    let midY = size.height / 2
    let inset = stroke / 2
    let usable = max(0, size.width - 2 * inset)
    let gap = (props.gapSize + stroke) / max(usable, 1) // round caps eat into the gap

    func x(_ f: Double) -> Double { inset + f * usable }

    func line(_ a: Double, _ b: Double, _ c: Color, _ w: Double) {
      guard b - a > 0.0001 else { return }
      var path = Path()
      path.move(to: CGPoint(x: x(a), y: midY))
      path.addLine(to: CGPoint(x: x(b), y: midY))
      ctx.stroke(path, with: .color(c), style: StrokeStyle(lineWidth: w, lineCap: .round))
    }

    func wave(_ a: Double, _ b: Double) {
      guard b - a > 0.0001 else { return }
      var path = Path()
      let x0 = x(a), x1 = x(b)
      var px = x0
      var first = true
      while px <= x1 {
        let y = midY + amp * sin(2 * .pi * (px - inset - phase) / wavelength)
        if first { path.move(to: CGPoint(x: px, y: y)); first = false } else { path.addLine(to: CGPoint(x: px, y: y)) }
        px += 2
      }
      let y1 = midY + amp * sin(2 * .pi * (x1 - inset - phase) / wavelength)
      path.addLine(to: CGPoint(x: x1, y: y1))
      ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
    }

    if determinate {
      let p = anim.currentProgress(now)
      if p < 1 - gap {
        line(p > 0 ? p + gap : 0, 1, track, trackStroke)
      }
      wave(0, p)
      if props.showStopIndicator {
        let s = min(WavyTokens.stopSize, trackStroke)
        let r = CGRect(x: size.width - inset - s / 2, y: midY - s / 2, width: s, height: s)
        ctx.fill(Path(ellipseIn: r), with: .color(color))
      }
      return
    }

    // Indeterminate: two lines with the M3 keyframes (1750ms cycle).
    let ms = (t * 1000).truncatingRemainder(dividingBy: 1750)
    func kf(_ delay: Double, _ dur: Double) -> Double {
      CubicBezier.emphasizedAccelerate(min(max((ms - delay) / dur, 0), 1))
    }
    let h1 = kf(0, 1000), t1 = kf(250, 1000), h2 = kf(650, 850), t2 = kf(900, 850)
    if h1 < 1 - gap { line(h1 > 0 ? h1 + gap : 0, 1, track, trackStroke) }
    if h1 - t1 > 0 { wave(t1, h1) }
    if t1 > gap {
      let s = h2 > 0 ? h2 + gap : 0
      let e = t1 < 1 ? t1 - gap : 1
      line(s, e, track, trackStroke)
    }
    if h2 - t2 > 0 { wave(t2, h2) }
    if t2 > gap { line(0, t2 < 1 ? t2 - gap : 1, track, trackStroke) }
  }

  // MARK: Circular

  private static func keyframesRotation(_ ms: Double) -> Double {
    // Additional rotation: +90° over 300ms every 1500ms (linear), see circularIndeterminateRotationAnimationSpec.
    let step = floor(ms / 1500)
    let within = ms - step * 1500
    return step * 90 + min(within / 300, 1) * 90
  }

  private func drawCircular(_ ctx: GraphicsContext, size: CGSize, t: Double, now: Date, color: Color, track: Color) {
    let stroke = props.thickness
    let side = min(size.width, size.height)
    let center = CGPoint(x: size.width / 2, y: size.height / 2)
    let ampMax = WavyTokens.circularAmplitude
    let radius = side / 2 - stroke / 2 - ampMax
    guard radius > 0 else { return }
    let amp = anim.currentAmplitude(now) * ampMax
    let circumference = 2 * .pi * radius
    let baseWavelength = props.wavelength > 0 ? props.wavelength : WavyTokens.circularWavelength
    let waves = max(1, (circumference / baseWavelength).rounded())
    let speed = props.waveSpeed >= 0 ? props.waveSpeed : baseWavelength
    let phaseRad = reduceMotion ? 0 : (t * speed / circumference) * 2 * .pi

    var startDeg: Double
    var sweep: Double
    if determinate {
      startDeg = -90
      sweep = anim.currentProgress(now)
    } else {
      let ms = (t * 1000).truncatingRemainder(dividingBy: 6000)
      let global = 1080 * ms / 6000
      startDeg = global + Self.keyframesRotation(ms) + 90 // CircularIndeterminateBaseRotation
      // progress keyframes: 0.1 → 0.87 (linear, 0-3000ms) → 0.1 (standard easing, 3000-6000ms)
      if ms < 3000 {
        sweep = 0.1 + (0.87 - 0.1) * (ms / 3000)
      } else {
        sweep = 0.87 + (0.1 - 0.87) * CubicBezier.standard((ms - 3000) / 3000)
      }
    }
    let gapDeg = (props.gapSize + stroke) / circumference * 360
    let sweepDeg = sweep * 360

    // Track
    let trackStart = startDeg + sweepDeg + min(sweepDeg, gapDeg)
    let trackSweep = 360 - sweepDeg - min(sweepDeg, gapDeg) * 2
    if trackSweep > 0 {
      var path = Path()
      path.addArc(center: center, radius: radius, startAngle: .degrees(trackStart),
                  endAngle: .degrees(trackStart + trackSweep), clockwise: false)
      ctx.stroke(path, with: .color(track), style: StrokeStyle(lineWidth: props.trackThickness, lineCap: .round))
    }

    // Active wave
    guard sweepDeg > 0.01 else { return }
    var path = Path()
    // ~8 points per wavelength, by arc length: smooth on large rings (fixed 2° steps left them lumpy)
    // without oversampling small ones.
    let stepLength = max(1.5, circumference / waves / 8)
    let steps = max(12, Int(circumference * sweep / stepLength))
    for i in 0...steps {
      let deg = startDeg + sweepDeg * Double(i) / Double(steps)
      let rad = deg * .pi / 180
      let r = radius + amp * sin(waves * rad - phaseRad)
      let pt = CGPoint(x: center.x + r * cos(rad), y: center.y + r * sin(rad))
      if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
    }
    ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round))
  }
}

/// Adapts the config to the field names the drawing code (ported from the RN module) uses.
private struct WavyProps {
  let thickness: Double
  let trackThickness: Double
  let wavelength: Double
  let waveSpeed: Double
  let gapSize: Double
  let showStopIndicator: Bool

  init(_ c: M3EWavyConfig) {
    thickness = c.thickness
    trackThickness = c.trackThickness
    wavelength = c.wavelength ?? 0
    waveSpeed = c.waveSpeed ?? -1
    gapSize = c.gapSize
    showStopIndicator = c.showStopIndicator
  }
}

/// The inputs that can restart motion of an idle indicator.
private struct WavyInputs: Equatable {
  let progress: Double?
  let amplitude: Double?
  let waveSpeed: Double?
  let flat: Bool
  init(_ c: M3EWavyConfig) { progress = c.progress; amplitude = c.amplitude; waveSpeed = c.waveSpeed; flat = c.flat }
}
