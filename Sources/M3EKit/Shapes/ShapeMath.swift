// Swift port of androidx.graphics.shapes (Utils.kt, Point.kt, CornerRounding.kt).
// Source: https://github.com/androidx/androidx/tree/androidx-main/graphics/graphics-shapes
// Licensed under the Apache License, Version 2.0.

import Foundation
import CoreGraphics

public struct M3EPoint: Equatable, Hashable {
  public var x: Double
  public var y: Double

  public init(_ x: Double, _ y: Double) {
    self.x = x
    self.y = y
  }

  static let zero = M3EPoint(0, 0)

  var distance: Double { (x * x + y * y).squareRoot() }
  var distanceSquared: Double { x * x + y * y }

  func dot(_ o: M3EPoint) -> Double { x * o.x + y * o.y }
  func dot(_ ox: Double, _ oy: Double) -> Double { x * ox + y * oy }

  /// True when `other` is clockwise from this vector.
  func clockwise(_ o: M3EPoint) -> Bool { x * o.y - y * o.x > 0 }

  var direction: M3EPoint {
    let d = distance
    precondition(d > 0, "Can't get the direction of a 0-length vector")
    return self / d
  }

  func rotate90() -> M3EPoint { M3EPoint(-y, x) }

  static prefix func - (p: M3EPoint) -> M3EPoint { M3EPoint(-p.x, -p.y) }
  static func + (a: M3EPoint, b: M3EPoint) -> M3EPoint { M3EPoint(a.x + b.x, a.y + b.y) }
  static func - (a: M3EPoint, b: M3EPoint) -> M3EPoint { M3EPoint(a.x - b.x, a.y - b.y) }
  static func * (a: M3EPoint, s: Double) -> M3EPoint { M3EPoint(a.x * s, a.y * s) }
  static func / (a: M3EPoint, s: Double) -> M3EPoint { M3EPoint(a.x / s, a.y / s) }

  func transformed(_ f: PointTransformer) -> M3EPoint { f(x, y) }
}

/// Maps a point to a new point. Mirrors `PointTransformer` in graphics-shapes.
public typealias PointTransformer = (_ x: Double, _ y: Double) -> M3EPoint

public struct CornerRounding: Equatable, Hashable {
  public let radius: Double
  public let smoothing: Double

  public init(radius: Double = 0, smoothing: Double = 0) {
    self.radius = radius
    self.smoothing = smoothing
  }

  public static let unrounded = CornerRounding()
}

enum ShapeMath {
  static let distanceEpsilon: Double = 1e-4
  static let angleEpsilon: Double = 1e-6
  static let relaxedDistanceEpsilon: Double = 5e-3
  static let floatPi: Double = .pi
  static let twoPi: Double = 2 * .pi

  static func distance(_ x: Double, _ y: Double) -> Double { (x * x + y * y).squareRoot() }
  static func distanceSquared(_ x: Double, _ y: Double) -> Double { x * x + y * y }

  static func directionVector(_ x: Double, _ y: Double) -> M3EPoint {
    let d = distance(x, y)
    precondition(d > 0, "Required distance greater than zero")
    return M3EPoint(x / d, y / d)
  }

  static func directionVector(angleRadians: Double) -> M3EPoint {
    M3EPoint(cos(angleRadians), sin(angleRadians))
  }

  static func radialToCartesian(radius: Double, angleRadians: Double, center: M3EPoint = .zero) -> M3EPoint {
    directionVector(angleRadians: angleRadians) * radius + center
  }

  static func square(_ x: Double) -> Double { x * x }

  static func interpolate(_ start: Double, _ stop: Double, _ fraction: Double) -> Double {
    (1 - fraction) * start + fraction * stop
  }

  static func interpolate(_ start: M3EPoint, _ stop: M3EPoint, _ fraction: Double) -> M3EPoint {
    M3EPoint(interpolate(start.x, stop.x, fraction), interpolate(start.y, stop.y, fraction))
  }

  /// Kotlin's `(num % mod + mod) % mod` with float remainder semantics.
  static func positiveModulo(_ num: Double, _ mod: Double) -> Double {
    let r = num.truncatingRemainder(dividingBy: mod)
    return (r + mod).truncatingRemainder(dividingBy: mod)
  }

  static func convex(_ previous: M3EPoint, _ current: M3EPoint, _ next: M3EPoint) -> Bool {
    (current - previous).clockwise(next - current)
  }

  static func progressInRange(_ progress: Double, _ from: Double, _ to: Double) -> Bool {
    if to >= from {
      return progress >= from && progress <= to
    }
    return progress >= from || progress <= to
  }

  static func progressDistance(_ p1: Double, _ p2: Double) -> Double {
    let d = abs(p1 - p2)
    return min(d, 1 - d)
  }
}
