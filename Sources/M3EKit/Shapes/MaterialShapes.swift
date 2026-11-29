// Swift port of androidx.compose.material3.MaterialShapes (Material 3 Expressive shape library).
// Licensed under the Apache License, Version 2.0.

import Foundation
import SwiftUI

/// The 35 Material 3 Expressive shapes, normalized into the [0, 1] square.
public enum MaterialShapes {
  public static let names: [String] = [
    "circle", "square", "slanted", "arch", "fan", "arrow", "semiCircle", "oval", "pill", "triangle",
    "diamond", "clamShell", "pentagon", "gem", "sunny", "verySunny", "cookie4Sided", "cookie6Sided",
    "cookie7Sided", "cookie9Sided", "cookie12Sided", "ghostish", "clover4Leaf", "clover8Leaf", "burst",
    "softBurst", "boom", "softBoom", "flower", "puffy", "puffyDiamond", "pixelCircle", "pixelTriangle",
    "bun", "heart",
  ]

  private static let lock = NSLock()
  private static var cache: [String: RoundedPolygon] = [:]

  /// Returns the normalized polygon for a shape name (case-insensitive). Unknown names fall back to circle.
  public static func named(_ name: String) -> RoundedPolygon {
    let key = name.lowercased()
    lock.lock(); defer { lock.unlock() }
    if let p = cache[key] { return p }
    let polygon = build(key).normalized()
    cache[key] = polygon
    return polygon
  }

  public static var circle: RoundedPolygon { named("circle") }
  public static var softBurst: RoundedPolygon { named("softBurst") }

  private static let r15 = CornerRounding(radius: 0.15)
  private static let r20 = CornerRounding(radius: 0.2)
  private static let r30 = CornerRounding(radius: 0.3)
  private static let r50 = CornerRounding(radius: 0.5)
  private static let r100 = CornerRounding(radius: 1)

  private static func build(_ key: String) -> RoundedPolygon {
    switch key {
    case "circle": return RoundedPolygon.circle(numVertices: 10)
    case "square": return RoundedPolygon.rectangle(width: 1, height: 1, rounding: r30)
    case "slanted":
      return custom([pnr(0.926, 0.970, 0.189, 0.811), pnr(-0.021, 0.967, 0.187, 0.057)], reps: 2)
    case "arch":
      return RoundedPolygon(numVertices: 4, perVertexRounding: [r100, r100, r20, r20]).rotated(degrees: -135)
    case "fan":
      return custom([pnr(1.004, 1.000, 0.148, 0.417), pnr(0.000, 1.000, 0.151), pnr(0.000, -0.003, 0.148), pnr(0.978, 0.020, 0.803)], reps: 1)
    case "arrow":
      return custom([pnr(0.500, 0.892, 0.313), pnr(-0.216, 1.050, 0.207), pnr(0.499, -0.160, 0.215, 1.000), pnr(1.225, 1.060, 0.211)], reps: 1)
    case "semicircle":
      return RoundedPolygon.rectangle(width: 1.6, height: 1, perVertexRounding: [r20, r20, r100, r100])
    case "oval":
      return RoundedPolygon.circle().scaled(1, 0.64).rotated(degrees: -45)
    case "pill":
      return custom([pnr(0.961, 0.039, 0.426), pnr(1.001, 0.428), pnr(1.000, 0.609, 1.000)], reps: 2, mirroring: true)
    case "triangle":
      return RoundedPolygon(numVertices: 3, rounding: r20).rotated(degrees: -90)
    case "diamond":
      return custom([pnr(0.500, 1.096, 0.151, 0.524), pnr(0.040, 0.500, 0.159)], reps: 2)
    case "clamshell":
      return custom([pnr(0.171, 0.841, 0.159), pnr(-0.020, 0.500, 0.140), pnr(0.170, 0.159, 0.159)], reps: 2)
    case "pentagon":
      return custom([pnr(0.500, -0.009, 0.172), pnr(1.030, 0.365, 0.164), pnr(0.828, 0.970, 0.169)], reps: 1, mirroring: true)
    case "gem":
      return custom([pnr(0.499, 1.023, 0.241, 0.778), pnr(-0.005, 0.792, 0.208), pnr(0.073, 0.258, 0.228), pnr(0.433, -0.000, 0.491)], reps: 1, mirroring: true)
    case "sunny":
      return RoundedPolygon.star(numVerticesPerRadius: 8, innerRadius: 0.8, rounding: r15)
    case "verysunny":
      return custom([pnr(0.500, 1.080, 0.085), pnr(0.358, 0.843, 0.085)], reps: 8)
    case "cookie4sided":
      return custom([pnr(1.237, 1.236, 0.258), pnr(0.500, 0.918, 0.233)], reps: 4)
    case "cookie6sided":
      return custom([pnr(0.723, 0.884, 0.394), pnr(0.500, 1.099, 0.398)], reps: 6)
    case "cookie7sided":
      return RoundedPolygon.star(numVerticesPerRadius: 7, innerRadius: 0.75, rounding: r50).rotated(degrees: -90)
    case "cookie9sided":
      return RoundedPolygon.star(numVerticesPerRadius: 9, innerRadius: 0.8, rounding: r50).rotated(degrees: -90)
    case "cookie12sided":
      return RoundedPolygon.star(numVerticesPerRadius: 12, innerRadius: 0.8, rounding: r50).rotated(degrees: -90)
    case "ghostish":
      return custom([pnr(0.500, 0, 1.000), pnr(1, 0, 1.000), pnr(1, 1.140, 0.254, 0.106), pnr(0.575, 0.906, 0.253)], reps: 1, mirroring: true)
    case "clover4leaf":
      return custom([pnr(0.500, 0.074), pnr(0.725, -0.099, 0.476)], reps: 4, mirroring: true)
    case "clover8leaf":
      return custom([pnr(0.500, 0.036), pnr(0.758, -0.101, 0.209)], reps: 8)
    case "burst":
      return custom([pnr(0.500, -0.006, 0.006), pnr(0.592, 0.158, 0.006)], reps: 12)
    case "softburst":
      return custom([pnr(0.193, 0.277, 0.053), pnr(0.176, 0.055, 0.053)], reps: 10)
    case "boom":
      return custom([pnr(0.457, 0.296, 0.007), pnr(0.500, -0.051, 0.007)], reps: 15)
    case "softboom":
      return custom([pnr(0.733, 0.454), pnr(0.839, 0.437, 0.532), pnr(0.949, 0.449, 0.439, 1.000), pnr(0.998, 0.478, 0.174)], reps: 16, mirroring: true)
    case "flower":
      return custom([pnr(0.370, 0.187), pnr(0.416, 0.049, 0.381), pnr(0.479, 0.001, 0.095)], reps: 8, mirroring: true)
    case "puffy":
      return custom([
        pnr(0.500, 0.053), pnr(0.545, -0.040, 0.405), pnr(0.670, -0.035, 0.426), pnr(0.717, 0.066, 0.574),
        pnr(0.722, 0.128), pnr(0.777, 0.002, 0.360), pnr(0.914, 0.149, 0.660), pnr(0.926, 0.289, 0.660),
        pnr(0.881, 0.346), pnr(0.940, 0.344, 0.126), pnr(1.003, 0.437, 0.255),
      ], reps: 2, mirroring: true).scaled(1, 0.742)
    case "puffydiamond":
      return custom([pnr(0.870, 0.130, 0.146), pnr(0.818, 0.357), pnr(1.000, 0.332, 0.853)], reps: 4, mirroring: true)
    case "pixelcircle":
      return custom([
        pnr(0.500, 0.000), pnr(0.704, 0.000), pnr(0.704, 0.065), pnr(0.843, 0.065),
        pnr(0.843, 0.148), pnr(0.926, 0.148), pnr(0.926, 0.296), pnr(1.000, 0.296),
      ], reps: 2, mirroring: true)
    case "pixeltriangle":
      return custom([
        pnr(0.110, 0.500), pnr(0.113, 0.000), pnr(0.287, 0.000), pnr(0.287, 0.087), pnr(0.421, 0.087),
        pnr(0.421, 0.170), pnr(0.560, 0.170), pnr(0.560, 0.265), pnr(0.674, 0.265), pnr(0.675, 0.344),
        pnr(0.789, 0.344), pnr(0.789, 0.439), pnr(0.888, 0.439),
      ], reps: 1, mirroring: true)
    case "bun":
      return custom([pnr(0.796, 0.500), pnr(0.853, 0.518, 1), pnr(0.992, 0.631, 1), pnr(0.968, 1.000, 1)], reps: 2, mirroring: true)
    case "heart":
      return custom([pnr(0.500, 0.268, 0.016), pnr(0.792, -0.066, 0.958), pnr(1.064, 0.276, 1.000), pnr(0.501, 0.946, 0.129)], reps: 1, mirroring: true)
    default:
      return RoundedPolygon.circle(numVertices: 10)
    }
  }

  private struct PointNRound {
    let o: M3EPoint
    let r: CornerRounding
  }

  private static func pnr(_ x: Double, _ y: Double, _ radius: Double = 0, _ smoothing: Double = 0) -> PointNRound {
    PointNRound(o: M3EPoint(x, y), r: radius == 0 && smoothing == 0 ? .unrounded : CornerRounding(radius: radius, smoothing: smoothing))
  }

  private static func toRadians(_ deg: Double) -> Double { deg / 360 * 2 * .pi }
  private static func angleDegrees(_ p: M3EPoint) -> Double { atan2(p.y, p.x) * 180 / .pi }

  private static func rotateDegrees(_ p: M3EPoint, _ angle: Double, _ center: M3EPoint) -> M3EPoint {
    let a = toRadians(angle)
    let off = p - center
    return M3EPoint(off.x * cos(a) - off.y * sin(a), off.x * sin(a) + off.y * cos(a)) + center
  }

  private static func doRepeat(_ points: [PointNRound], reps: Int, center: M3EPoint, mirroring: Bool) -> [PointNRound] {
    if mirroring {
      var out: [PointNRound] = []
      let angles = points.map { angleDegrees($0.o - center) }
      let distances = points.map { ($0.o - center).distance }
      let actualReps = reps * 2
      let sectionAngle = 360.0 / Double(actualReps)
      for it in 0..<actualReps {
        for index in points.indices {
          let i = it % 2 == 0 ? index : points.count - 1 - index
          if i > 0 || it % 2 == 0 {
            let a = toRadians(sectionAngle * Double(it) +
              (it % 2 == 0 ? angles[i] : sectionAngle - angles[i] + 2 * angles[0]))
            let finalPoint = M3EPoint(cos(a), sin(a)) * distances[i] + center
            out.append(PointNRound(o: finalPoint, r: points[i].r))
          }
        }
      }
      return out
    }
    let np = points.count
    return (0..<(np * reps)).map { it in
      let point = rotateDegrees(points[it % np].o, Double(it / np) * 360.0 / Double(reps), center)
      return PointNRound(o: point, r: points[it % np].r)
    }
  }

  private static func custom(_ pnr: [PointNRound], reps: Int, center: M3EPoint = M3EPoint(0.5, 0.5), mirroring: Bool = false) -> RoundedPolygon {
    let actual = doRepeat(pnr, reps: reps, center: center, mirroring: mirroring)
    var vertices: [Double] = []
    vertices.reserveCapacity(actual.count * 2)
    for p in actual {
      vertices.append(p.o.x)
      vertices.append(p.o.y)
    }
    return RoundedPolygon(vertices: vertices, perVertexRounding: actual.map { $0.r }, centerX: center.x, centerY: center.y)
  }
}

// MARK: - Path conversion

extension Array where Element == Cubic {
  /// Builds a closed CGPath from cubics (mirrors `pathFromCubics` with startAngle = 0).
  func cgPath() -> CGMutablePath {
    let path = CGMutablePath()
    guard let first = self.first else { return path }
    path.move(to: CGPoint(x: first.anchor0X, y: first.anchor0Y))
    for c in self {
      path.addCurve(to: CGPoint(x: c.anchor1X, y: c.anchor1Y),
                    control1: CGPoint(x: c.control0X, y: c.control0Y),
                    control2: CGPoint(x: c.control1X, y: c.control1Y))
    }
    path.closeSubpath()
    return path
  }
}

extension RoundedPolygon {
  func cgPath() -> CGMutablePath { cubics.cgPath() }
}

/// A SwiftUI `Shape` for any RoundedPolygon (scaled to fill the rect, centered).
public struct PolygonShape: Shape {
  let polygon: RoundedPolygon

  public init(_ polygon: RoundedPolygon) { self.polygon = polygon }

  public func path(in rect: CGRect) -> Path {
    var t = CGAffineTransform(scaleX: rect.width, y: rect.height)
    guard let scaled = polygon.cgPath().copy(using: &t) else { return Path() }
    let b = scaled.boundingBoxOfPath
    var tr = CGAffineTransform(translationX: rect.midX - b.midX, y: rect.midY - b.midY)
    return Path(scaled.copy(using: &tr) ?? scaled)
  }
}

/// An animatable SwiftUI `Shape` that morphs between two polygons.
public struct MorphShape: Shape {
  let morph: Morph
  public var progress: Double

  public init(morph: Morph, progress: Double) {
    self.morph = morph
    self.progress = progress
  }

  public var animatableData: Double {
    get { progress }
    set { progress = newValue }
  }

  public func path(in rect: CGRect) -> Path {
    var t = CGAffineTransform(scaleX: rect.width, y: rect.height)
    guard let scaled = morph.asCubics(progress).cgPath().copy(using: &t) else { return Path() }
    let b = scaled.boundingBoxOfPath
    var tr = CGAffineTransform(translationX: rect.midX - b.midX, y: rect.midY - b.midY)
    return Path(scaled.copy(using: &tr) ?? scaled)
  }
}

// Polygons and morphs are immutable once built, so they are safe to share across threads.
extension RoundedPolygon: @unchecked Sendable {}
extension Morph: @unchecked Sendable {}
