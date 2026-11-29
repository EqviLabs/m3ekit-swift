// Renders any of the 35 M3 Expressive shapes, morphing with a spring when the shape changes.
import SwiftUI

/// The 35 Material 3 Expressive shapes. Each case is a SwiftUI `Shape`:
///
///     Image("avatar").clipShape(M3EShape.cookie9Sided)
public enum M3EShape: String, CaseIterable, Sendable, Shape {
  case circle, square, slanted, arch, fan, arrow, semiCircle, oval, pill, triangle
  case diamond, clamShell, pentagon, gem, sunny, verySunny, cookie4Sided, cookie6Sided
  case cookie7Sided, cookie9Sided, cookie12Sided, ghostish, clover4Leaf, clover8Leaf, burst
  case softBurst, boom, softBoom, flower, puffy, puffyDiamond, pixelCircle, pixelTriangle
  case bun, heart

  /// The normalized polygon (for building your own `Morph`s).
  public var polygon: RoundedPolygon { MaterialShapes.named(rawValue) }

  public func path(in rect: CGRect) -> Path {
    PolygonShape(polygon).path(in: rect)
  }
}

/// Which motion-scheme spring drives a morph.
public enum M3ESpatialSpring: String, CaseIterable, Sendable {
  case defaultSpatial, fastSpatial, slowSpatial
}

/// A filled M3 Expressive shape that morphs with a spring when `shape` changes.
///
///     M3EMaterialShape(selected ? .cookie9Sided : .circle, color: .orange)
public struct M3EMaterialShape: View {
  let shape: M3EShape
  let color: Color?
  let rotation: Double
  let spinDuration: Double
  let motion: M3ESpatialSpring

  @Environment(\.m3eTheme) private var theme
  @State private var fromShape: M3EShape?
  @State private var toShape: M3EShape?
  @State private var progress: Double = 1

  /// - Parameters:
  ///   - rotation: degrees.
  ///   - spinDuration: seconds per full turn for continuous spinning; 0 = off.
  public init(_ shape: M3EShape, color: Color? = nil, rotation: Double = 0, spinDuration: Double = 0,
              motion: M3ESpatialSpring = .defaultSpatial) {
    self.shape = shape
    self.color = color
    self.rotation = rotation
    self.spinDuration = spinDuration
    self.motion = motion
  }

  private static var morphCache: [String: Morph] = [:]
  private static let lock = NSLock()
  static func morph(_ a: M3EShape, _ b: M3EShape) -> Morph {
    let key = a.rawValue + ">" + b.rawValue
    lock.lock(); defer { lock.unlock() }
    if let m = morphCache[key] { return m }
    let m = Morph(a.polygon, b.polygon)
    morphCache[key] = m
    return m
  }

  public var body: some View {
    let spring: M3ESpring = motion == .fastSpatial ? theme.motion.fastSpatial
      : motion == .slowSpatial ? theme.motion.slowSpatial : theme.motion.defaultSpatial
    Group {
      if spinDuration > 0 {
        // Spinning runs on Core Animation (render server): no per-frame SwiftUI updates or path rebuilds.
        M3EAnimationGate { paused in
          M3EShapeLayer(from: fromShape ?? shape, to: toShape ?? shape, morphing: fromShape != nil,
                        color: color ?? theme.colors.primary, rotation: rotation, spinDuration: spinDuration,
                        paused: paused, spring: spring)
        }
      } else {
        MorphShape(morph: Self.morph(fromShape ?? shape, toShape ?? shape), progress: progress)
          .fill(color ?? theme.colors.primary)
          .rotationEffect(.degrees(rotation))
          .animation(spring.animation, value: rotation)
      }
    }
    .aspectRatio(1, contentMode: .fit)
    .onAppear { if toShape == nil { toShape = shape } }
    .m3eOnChange(of: shape) { new in
      fromShape = toShape ?? new
      toShape = new
      progress = 0
      // Next runloop so the reset to 0 commits before the spring back to 1 starts.
      DispatchQueue.main.async { withAnimation(spring.animation) { progress = 1 } }
    }
    .accessibilityHidden(true)
  }
}
