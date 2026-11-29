// SwiftUI port of androidx.compose.material3.LoadingIndicator / ContainedLoadingIndicator.
import SwiftUI

enum LoadingIndicatorDefaults {
  static let containerSize: CGFloat = 48
  static let indicatorSize: CGFloat = 38
  static let activeIndicatorScale = indicatorSize / containerSize

  static let indeterminateShapes = ["softBurst", "cookie9Sided", "pentagon", "pill", "sunny", "cookie4Sided", "oval"]

  static let globalRotationDuration = 4.666
  static let morphInterval = 0.650
  static let morphSpring = SpringCurve(dampingRatio: 0.6, stiffness: 200)
  /// Compose ends the morph spring once it's within `visibilityThreshold = 0.1`.
  static let morphDuration = morphSpring.duration(visibilityThreshold: 0.1)

  private static var cache: [String: (morphs: [Morph], scale: Double)] = [:]
  private static let lock = NSLock()

  static func determinatePolygons() -> [RoundedPolygon] {
    [MaterialShapes.circle.rotated(degrees: 360.0 / 20), MaterialShapes.softBurst]
  }

  /// Builds (and caches) the morph sequence plus the shared scale factor.
  static func sequence(names: [String]?, determinate: Bool) -> (morphs: [Morph], scale: Double) {
    let key = (determinate ? "d:" : "i:") + (names ?? []).joined(separator: ",")
    lock.lock(); defer { lock.unlock() }
    if let hit = cache[key] { return hit }

    var polygons: [RoundedPolygon]
    if let names, names.count >= 2 {
      polygons = names.map { MaterialShapes.named($0) }
    } else {
      polygons = determinate ? determinatePolygons() : indeterminateShapes.map { MaterialShapes.named($0) }
    }
    var morphs: [Morph] = []
    for i in polygons.indices {
      if i + 1 < polygons.count {
        morphs.append(Morph(polygons[i].normalized(), polygons[i + 1].normalized()))
      } else if !determinate {
        morphs.append(Morph(polygons[i].normalized(), polygons[0].normalized()))
      }
    }
    // calculateScaleFactor
    var scale = 1.0
    for p in polygons {
      let b = p.calculateBounds()
      let mb = p.calculateMaxBounds()
      let sx = (b[2] - b[0]) / (mb[2] - mb[0])
      let sy = (b[3] - b[1]) / (mb[3] - mb[1])
      scale = min(scale, max(sx, sy))
    }
    let result = (morphs, scale * Double(activeIndicatorScale))
    cache[key] = result
    return result
  }

  /// Mirrors `processPath` + `rotate(...)` in LoadingIndicator.kt.
  static func path(morph: Morph, progress: Double, rotationDegrees: Double, size: CGSize, scale: Double) -> Path {
    let side = min(size.width, size.height)
    var t = CGAffineTransform(scaleX: side * scale, y: side * scale)
    guard let scaled = morph.asCubics(progress).cgPath().copy(using: &t) else { return Path() }
    let b = scaled.boundingBoxOfPath
    let cx = size.width / 2, cy = size.height / 2
    var tr = CGAffineTransform(translationX: cx, y: cy)
      .rotated(by: rotationDegrees * .pi / 180)
      .translatedBy(x: -b.midX, y: -b.midY)
    return Path(scaled.copy(using: &tr) ?? scaled)
  }
}

/// Animatable determinate shape (so progress changes from JS glide instead of jump).
private struct DeterminateLoadingShape: Shape {
  let morphs: [Morph]
  let scale: Double
  var progress: Double

  var animatableData: Double {
    get { progress }
    set { progress = newValue }
  }

  func path(in rect: CGRect) -> Path {
    let p = min(max(progress, 0), 1)
    let n = morphs.count
    let active = min(Int(Double(n) * p), n - 1)
    let adjusted = (p == 1 && active == n - 1) ? 1 : (p * Double(n)).truncatingRemainder(dividingBy: 1)
    return LoadingIndicatorDefaults.path(morph: morphs[active], progress: adjusted, rotationDegrees: -p * 180,
                                         size: rect.size, scale: scale)
      .offsetBy(dx: rect.minX, dy: rect.minY)
  }
}

/// M3 Expressive loading indicator: a shape morphing through the M3E shape sequence.
///
///     M3ELoadingIndicator()                    // indeterminate
///     M3ELoadingIndicator(contained: true)     // in a primaryContainer circle
///     M3ELoadingIndicator(progress: 0.4)       // determinate
public struct M3ELoadingIndicator: View {
  let progress: Double?
  let contained: Bool
  let color: Color?
  let containerColor: Color?
  let shapes: [M3EShape]?
  let size: CGFloat
  let respectReduceMotion: Bool

  @Environment(\.m3eTheme) private var theme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var start = Date()

  /// - Parameters:
  ///   - progress: 0...1 for determinate, nil for indeterminate.
  ///   - shapes: shapes to morph through (at least 2). Defaults follow the M3E spec.
  ///   - size: container size (the M3 default is 48).
  ///   - respectReduceMotion: with Reduce Motion on, only the slow global rotation runs.
  public init(progress: Double? = nil, contained: Bool = false, color: Color? = nil, containerColor: Color? = nil,
              shapes: [M3EShape]? = nil, size: CGFloat = 48, respectReduceMotion: Bool = true) {
    self.progress = progress
    self.contained = contained
    self.color = color
    self.containerColor = containerColor
    self.shapes = shapes
    self.size = size
    self.respectReduceMotion = respectReduceMotion
  }

  public var body: some View {
    let indicatorColor = color ?? (contained ? theme.colors.onPrimaryContainer : theme.colors.primary)
    let container = containerColor ?? (contained ? theme.colors.primaryContainer : .clear)
    ZStack {
      if contained { Circle().fill(container) }
      indicator(color: indicatorColor).aspectRatio(1, contentMode: .fit)
    }
    .frame(width: size, height: size)
    .accessibilityElement()
    .accessibilityLabel("Loading")
    .accessibilityValue(progress.map { "\(Int(min(max($0, 0), 1) * 100)) percent" } ?? "")
    .accessibilityAddTraits(.updatesFrequently)
  }

  @ViewBuilder
  private func indicator(color: Color) -> some View {
    let names = shapes?.map(\.rawValue)
    if let progress {
      let seq = LoadingIndicatorDefaults.sequence(names: names, determinate: true)
      DeterminateLoadingShape(morphs: seq.morphs, scale: seq.scale, progress: progress)
        .fill(color)
        .animation(theme.motion.defaultEffects.animation, value: progress)
    } else {
      let seq = LoadingIndicatorDefaults.sequence(names: names, determinate: false)
      let slow = respectReduceMotion && reduceMotion
      M3EAnimationGate { paused in
        TimelineView(.animation(minimumInterval: m3eAnimationInterval, paused: paused)) { timeline in
          Canvas { ctx, size in
            let t = timeline.date.timeIntervalSince(start)
            let (morphIndex, progress, rotation) = Self.indeterminateState(t: t, count: seq.morphs.count, reduceMotion: slow)
            let path = LoadingIndicatorDefaults.path(morph: seq.morphs[morphIndex], progress: progress,
                                                     rotationDegrees: rotation, size: size, scale: seq.scale)
            ctx.fill(path, with: .color(color))
          }
        }
      }
    }
  }

  /// Time-based equivalent of the coroutine loop in `LoadingIndicatorImpl` (indeterminate):
  /// every 650ms a spring (ζ=0.6, k=200) morphs to the next shape and adds a quarter turn,
  /// on top of a linear 4666ms global rotation.
  static func indeterminateState(t: Double, count: Int, reduceMotion: Bool) -> (Int, Double, Double) {
    let global = 360 * (t.truncatingRemainder(dividingBy: LoadingIndicatorDefaults.globalRotationDuration)) /
      LoadingIndicatorDefaults.globalRotationDuration
    if reduceMotion {
      return (0, 0, global)
    }
    let interval = max(LoadingIndicatorDefaults.morphInterval, LoadingIndicatorDefaults.morphDuration)
    let cycle = Int(t / interval)
    let local = t - Double(cycle) * interval
    var index = cycle % count
    var targetAngle = Double((cycle + 1) % 4) * 90 // starts at QuarterRotation, +90 per finished morph
    var progress: Double
    if local < LoadingIndicatorDefaults.morphDuration {
      progress = LoadingIndicatorDefaults.morphSpring.value(local)
    } else {
      // Morph finished: Compose snaps progress to 0 on the next shape and advances the target angle.
      index = (cycle + 1) % count
      targetAngle = Double((cycle + 2) % 4) * 90
      progress = 0
    }
    return (index, progress, progress * 90 + targetAngle + global)
  }
}
