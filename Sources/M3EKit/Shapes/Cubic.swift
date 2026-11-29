// Swift port of androidx.graphics.shapes.Cubic
// Licensed under the Apache License, Version 2.0.

import Foundation

/// A cubic bezier curve: two anchors and two control points.
public struct Cubic: Equatable {
  var points: [Double]

  init(points: [Double]) {
    precondition(points.count == 8, "Points array size should be 8")
    self.points = points
  }

  public init(_ a0x: Double, _ a0y: Double, _ c0x: Double, _ c0y: Double,
              _ c1x: Double, _ c1y: Double, _ a1x: Double, _ a1y: Double) {
    self.points = [a0x, a0y, c0x, c0y, c1x, c1y, a1x, a1y]
  }

  init(_ anchor0: M3EPoint, _ control0: M3EPoint, _ control1: M3EPoint, _ anchor1: M3EPoint) {
    self.init(anchor0.x, anchor0.y, control0.x, control0.y, control1.x, control1.y, anchor1.x, anchor1.y)
  }

  public var anchor0X: Double { points[0] }
  public var anchor0Y: Double { points[1] }
  public var control0X: Double { points[2] }
  public var control0Y: Double { points[3] }
  public var control1X: Double { points[4] }
  public var control1Y: Double { points[5] }
  public var anchor1X: Double { points[6] }
  public var anchor1Y: Double { points[7] }

  func pointOnCurve(_ t: Double) -> M3EPoint {
    let u = 1 - t
    return M3EPoint(
      anchor0X * (u * u * u) + control0X * (3 * t * u * u) + control1X * (3 * t * t * u) + anchor1X * (t * t * t),
      anchor0Y * (u * u * u) + control0Y * (3 * t * u * u) + control1Y * (3 * t * t * u) + anchor1Y * (t * t * t)
    )
  }

  func zeroLength() -> Bool {
    abs(anchor0X - anchor1X) < ShapeMath.distanceEpsilon && abs(anchor0Y - anchor1Y) < ShapeMath.distanceEpsilon
  }

  func convexTo(_ next: Cubic) -> Bool {
    ShapeMath.convex(M3EPoint(anchor0X, anchor0Y), M3EPoint(anchor1X, anchor1Y), M3EPoint(next.anchor1X, next.anchor1Y))
  }

  private func zeroIsh(_ v: Double) -> Bool { abs(v) < ShapeMath.distanceEpsilon }

  /// Returns [minX, minY, maxX, maxY].
  func calculateBounds(approximate: Bool = false) -> [Double] {
    if zeroLength() {
      return [anchor0X, anchor0Y, anchor0X, anchor0Y]
    }
    var minX = min(anchor0X, anchor1X)
    var minY = min(anchor0Y, anchor1Y)
    var maxX = max(anchor0X, anchor1X)
    var maxY = max(anchor0Y, anchor1Y)

    if approximate {
      return [
        min(minX, min(control0X, control1X)),
        min(minY, min(control0Y, control1Y)),
        max(maxX, max(control0X, control1X)),
        max(maxY, max(control0Y, control1Y)),
      ]
    }

    func consider(_ t: Double, x: Bool) {
      guard t >= 0 && t <= 1 else { return }
      let p = pointOnCurve(t)
      if x {
        if p.x < minX { minX = p.x }
        if p.x > maxX { maxX = p.x }
      } else {
        if p.y < minY { minY = p.y }
        if p.y > maxY { maxY = p.y }
      }
    }

    let xa = -anchor0X + 3 * control0X - 3 * control1X + anchor1X
    let xb = 2 * anchor0X - 4 * control0X + 2 * control1X
    let xc = -anchor0X + control0X
    if zeroIsh(xa) {
      if xb != 0 { consider(2 * xc / (-2 * xb), x: true) }
    } else {
      let xs = xb * xb - 4 * xa * xc
      if xs >= 0 {
        consider((-xb + xs.squareRoot()) / (2 * xa), x: true)
        consider((-xb - xs.squareRoot()) / (2 * xa), x: true)
      }
    }

    let ya = -anchor0Y + 3 * control0Y - 3 * control1Y + anchor1Y
    let yb = 2 * anchor0Y - 4 * control0Y + 2 * control1Y
    let yc = -anchor0Y + control0Y
    if zeroIsh(ya) {
      if yb != 0 { consider(2 * yc / (-2 * yb), x: false) }
    } else {
      let ys = yb * yb - 4 * ya * yc
      if ys >= 0 {
        consider((-yb + ys.squareRoot()) / (2 * ya), x: false)
        consider((-yb - ys.squareRoot()) / (2 * ya), x: false)
      }
    }
    return [minX, minY, maxX, maxY]
  }

  public func split(_ t: Double) -> (Cubic, Cubic) {
    let u = 1 - t
    let p = pointOnCurve(t)
    return (
      Cubic(
        anchor0X, anchor0Y,
        anchor0X * u + control0X * t, anchor0Y * u + control0Y * t,
        anchor0X * (u * u) + control0X * (2 * u * t) + control1X * (t * t),
        anchor0Y * (u * u) + control0Y * (2 * u * t) + control1Y * (t * t),
        p.x, p.y
      ),
      Cubic(
        p.x, p.y,
        control0X * (u * u) + control1X * (2 * u * t) + anchor1X * (t * t),
        control0Y * (u * u) + control1Y * (2 * u * t) + anchor1Y * (t * t),
        control1X * u + anchor1X * t, control1Y * u + anchor1Y * t,
        anchor1X, anchor1Y
      )
    )
  }

  public func reverse() -> Cubic {
    Cubic(anchor1X, anchor1Y, control1X, control1Y, control0X, control0Y, anchor0X, anchor0Y)
  }

  public func transformed(_ f: PointTransformer) -> Cubic {
    var out = points
    for i in stride(from: 0, to: 8, by: 2) {
      let r = f(points[i], points[i + 1])
      out[i] = r.x
      out[i + 1] = r.y
    }
    return Cubic(points: out)
  }

  static func interpolate(_ c1: Cubic, _ c2: Cubic, _ progress: Double) -> Cubic {
    var out = [Double](repeating: 0, count: 8)
    for i in 0..<8 {
      out[i] = ShapeMath.interpolate(c1.points[i], c2.points[i], progress)
    }
    return Cubic(points: out)
  }

  public static func straightLine(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double) -> Cubic {
    Cubic(
      x0, y0,
      ShapeMath.interpolate(x0, x1, 1.0 / 3.0), ShapeMath.interpolate(y0, y1, 1.0 / 3.0),
      ShapeMath.interpolate(x0, x1, 2.0 / 3.0), ShapeMath.interpolate(y0, y1, 2.0 / 3.0),
      x1, y1
    )
  }

  public static func circularArc(_ centerX: Double, _ centerY: Double,
                                 _ x0: Double, _ y0: Double,
                                 _ x1: Double, _ y1: Double) -> Cubic {
    let p0d = ShapeMath.directionVector(x0 - centerX, y0 - centerY)
    let p1d = ShapeMath.directionVector(x1 - centerX, y1 - centerY)
    let rotatedP0 = p0d.rotate90()
    let rotatedP1 = p1d.rotate90()
    let clockwise = rotatedP0.dot(x1 - centerX, y1 - centerY) >= 0
    let cosa = p0d.dot(p1d)
    if cosa > 0.999 { return straightLine(x0, y0, x1, y1) }
    let k = ShapeMath.distance(x0 - centerX, y0 - centerY) * 4.0 / 3.0 *
      ((2 * (1 - cosa)).squareRoot() - (1 - cosa * cosa).squareRoot()) / (1 - cosa) *
      (clockwise ? 1.0 : -1.0)
    return Cubic(
      x0, y0,
      x0 + rotatedP0.x * k, y0 + rotatedP0.y * k,
      x1 - rotatedP1.x * k, y1 - rotatedP1.y * k,
      x1, y1
    )
  }

  static func empty(_ x0: Double, _ y0: Double) -> Cubic {
    Cubic(x0, y0, x0, y0, x0, y0, x0, y0)
  }
}
