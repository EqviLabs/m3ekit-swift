// Swift port of androidx.graphics.shapes.RoundedPolygon (+ Shapes.kt factories)
// Licensed under the Apache License, Version 2.0.

import Foundation

public final class RoundedPolygon {
  public let features: [Feature]
  let center: M3EPoint
  public let cubics: [Cubic]

  public var centerX: Double { center.x }
  public var centerY: Double { center.y }

  init(features: [Feature], center: M3EPoint) {
    self.features = features
    self.center = center
    self.cubics = RoundedPolygon.buildCubics(features: features, center: center)
  }

  private static func buildCubics(features: [Feature], center: M3EPoint) -> [Cubic] {
    var out: [Cubic] = []
    var firstCubic: Cubic?
    var lastCubic: Cubic?
    var firstFeatureSplitStart: [Cubic]?
    var firstFeatureSplitEnd: [Cubic]?

    if features.count > 0 && features[0].cubics.count == 3 {
      let (start, end) = features[0].cubics[1].split(0.5)
      firstFeatureSplitStart = [features[0].cubics[0], start]
      firstFeatureSplitEnd = [end, features[0].cubics[2]]
    }

    var i = 0
    outer: while i <= features.count {
      let featureCubics: [Cubic]
      if i == 0, let e = firstFeatureSplitEnd {
        featureCubics = e
      } else if i == features.count {
        if let s = firstFeatureSplitStart { featureCubics = s } else { break outer }
      } else {
        featureCubics = features[i].cubics
      }
      for cubic in featureCubics {
        if !cubic.zeroLength() {
          if let l = lastCubic { out.append(l) }
          lastCubic = cubic
          if firstCubic == nil { firstCubic = cubic }
        } else if var l = lastCubic {
          l.points[6] = cubic.anchor1X
          l.points[7] = cubic.anchor1Y
          lastCubic = l
        }
      }
      i += 1
    }

    if let l = lastCubic, let f = firstCubic {
      out.append(Cubic(l.anchor0X, l.anchor0Y, l.control0X, l.control0Y, l.control1X, l.control1Y, f.anchor0X, f.anchor0Y))
    } else {
      out.append(Cubic(center.x, center.y, center.x, center.y, center.x, center.y, center.x, center.y))
    }
    return out
  }

  public func transformed(_ f: PointTransformer) -> RoundedPolygon {
    RoundedPolygon(features: features.map { $0.transformed(f) }, center: center.transformed(f))
  }

  /// Rotates the polygon by `degrees` around the origin (matches Compose `Matrix.rotateZ`).
  public func rotated(degrees: Double) -> RoundedPolygon {
    let a = degrees * .pi / 180
    let c = cos(a), s = sin(a)
    return transformed { x, y in M3EPoint(x * c - y * s, x * s + y * c) }
  }

  public func scaled(_ sx: Double, _ sy: Double) -> RoundedPolygon {
    transformed { x, y in M3EPoint(x * sx, y * sy) }
  }

  /// Fits the polygon into the [0, 1] square, keeping its aspect ratio.
  public func normalized() -> RoundedPolygon {
    let b = calculateBounds()
    let width = b[2] - b[0]
    let height = b[3] - b[1]
    let side = max(width, height)
    let offsetX = (side - width) / 2 - b[0]
    let offsetY = (side - height) / 2 - b[1]
    return transformed { x, y in M3EPoint((x + offsetX) / side, (y + offsetY) / side) }
  }

  public func calculateMaxBounds() -> [Double] {
    var maxDistSquared = 0.0
    for cubic in cubics {
      let anchorDistance = ShapeMath.distanceSquared(cubic.anchor0X - centerX, cubic.anchor0Y - centerY)
      let mid = cubic.pointOnCurve(0.5)
      let middleDistance = ShapeMath.distanceSquared(mid.x - centerX, mid.y - centerY)
      maxDistSquared = max(maxDistSquared, max(anchorDistance, middleDistance))
    }
    let d = maxDistSquared.squareRoot()
    return [centerX - d, centerY - d, centerX + d, centerY + d]
  }

  public func calculateBounds(approximate: Bool = true) -> [Double] {
    var minX = Double.greatestFiniteMagnitude
    var minY = Double.greatestFiniteMagnitude
    // Kotlin's Float.MIN_VALUE is the smallest positive value; preserved for parity.
    var maxX = Double.leastNonzeroMagnitude
    var maxY = Double.leastNonzeroMagnitude
    for cubic in cubics {
      let b = cubic.calculateBounds(approximate: approximate)
      minX = min(minX, b[0])
      minY = min(minY, b[1])
      maxX = max(maxX, b[2])
      maxY = max(maxY, b[3])
    }
    return [minX, minY, maxX, maxY]
  }

  // MARK: - Factories

  public convenience init(numVertices: Int, radius: Double = 1, centerX: Double = 0, centerY: Double = 0,
                          rounding: CornerRounding = .unrounded, perVertexRounding: [CornerRounding]? = nil) {
    self.init(
      vertices: RoundedPolygon.verticesFromNumVerts(numVertices, radius, centerX, centerY),
      rounding: rounding,
      perVertexRounding: perVertexRounding,
      centerX: centerX,
      centerY: centerY
    )
  }

  public static let unsetCenter = -Double.greatestFiniteMagnitude

  public convenience init(vertices: [Double], rounding: CornerRounding = .unrounded,
                          perVertexRounding: [CornerRounding]? = nil,
                          centerX: Double = RoundedPolygon.unsetCenter,
                          centerY: Double = RoundedPolygon.unsetCenter) {
    precondition(vertices.count >= 6, "Polygons must have at least 3 vertices")
    precondition(vertices.count % 2 == 0, "The vertices array should have even size")
    if let pvr = perVertexRounding {
      precondition(pvr.count * 2 == vertices.count, "perVertexRounding list should be either nil or match vertex count")
    }
    let n = vertices.count / 2
    var roundedCorners: [RoundedCorner] = []
    for i in 0..<n {
      let vtxRounding = perVertexRounding?[i] ?? rounding
      let prevIndex = ((i + n - 1) % n) * 2
      let nextIndex = ((i + 1) % n) * 2
      roundedCorners.append(RoundedCorner(
        M3EPoint(vertices[prevIndex], vertices[prevIndex + 1]),
        M3EPoint(vertices[i * 2], vertices[i * 2 + 1]),
        M3EPoint(vertices[nextIndex], vertices[nextIndex + 1]),
        vtxRounding
      ))
    }

    let cutAdjusts: [(Double, Double)] = (0..<n).map { ix in
      let expectedRoundCut = roundedCorners[ix].expectedRoundCut + roundedCorners[(ix + 1) % n].expectedRoundCut
      let expectedCut = roundedCorners[ix].expectedCut + roundedCorners[(ix + 1) % n].expectedCut
      let vtxX = vertices[ix * 2], vtxY = vertices[ix * 2 + 1]
      let nextVtxX = vertices[((ix + 1) % n) * 2], nextVtxY = vertices[((ix + 1) % n) * 2 + 1]
      let sideSize = ShapeMath.distance(vtxX - nextVtxX, vtxY - nextVtxY)
      if expectedRoundCut > sideSize {
        return (sideSize / expectedRoundCut, 0)
      } else if expectedCut > sideSize {
        return (1, (sideSize - expectedRoundCut) / (expectedCut - expectedRoundCut))
      }
      return (1, 1)
    }

    var corners: [[Cubic]] = []
    for i in 0..<n {
      var allowedCuts: [Double] = []
      for delta in 0...1 {
        let (roundCutRatio, cutRatio) = cutAdjusts[(i + n - 1 + delta) % n]
        allowedCuts.append(
          roundedCorners[i].expectedRoundCut * roundCutRatio +
            (roundedCorners[i].expectedCut - roundedCorners[i].expectedRoundCut) * cutRatio
        )
      }
      corners.append(roundedCorners[i].getCubics(allowedCuts[0], allowedCuts[1]))
    }

    var tempFeatures: [Feature] = []
    for i in 0..<n {
      let prevVtxIndex = (i + n - 1) % n
      let nextVtxIndex = (i + 1) % n
      let curr = M3EPoint(vertices[i * 2], vertices[i * 2 + 1])
      let prev = M3EPoint(vertices[prevVtxIndex * 2], vertices[prevVtxIndex * 2 + 1])
      let next = M3EPoint(vertices[nextVtxIndex * 2], vertices[nextVtxIndex * 2 + 1])
      let isConvex = ShapeMath.convex(prev, curr, next)
      tempFeatures.append(.corner(corners[i], convex: isConvex))
      let last = corners[i].last!, first = corners[(i + 1) % n].first!
      tempFeatures.append(.edge([Cubic.straightLine(last.anchor1X, last.anchor1Y, first.anchor0X, first.anchor0Y)]))
    }

    let c: M3EPoint
    if centerX == RoundedPolygon.unsetCenter || centerY == RoundedPolygon.unsetCenter {
      c = RoundedPolygon.calculateCenter(vertices)
    } else {
      c = M3EPoint(centerX, centerY)
    }
    self.init(features: tempFeatures, center: c)
  }

  static func calculateCenter(_ vertices: [Double]) -> M3EPoint {
    var cx = 0.0, cy = 0.0
    var i = 0
    while i < vertices.count {
      cx += vertices[i]
      cy += vertices[i + 1]
      i += 2
    }
    let n = Double(vertices.count / 2)
    return M3EPoint(cx / n, cy / n)
  }

  static func verticesFromNumVerts(_ numVertices: Int, _ radius: Double, _ centerX: Double, _ centerY: Double) -> [Double] {
    var result: [Double] = []
    result.reserveCapacity(numVertices * 2)
    for i in 0..<numVertices {
      let v = ShapeMath.radialToCartesian(radius: radius, angleRadians: .pi / Double(numVertices) * 2 * Double(i)) + M3EPoint(centerX, centerY)
      result.append(v.x)
      result.append(v.y)
    }
    return result
  }

  // MARK: - Shapes.kt

  public static func circle(numVertices: Int = 8, radius: Double = 1, centerX: Double = 0, centerY: Double = 0) -> RoundedPolygon {
    precondition(numVertices >= 3, "Circle must have at least three vertices")
    let theta = Double.pi / Double(numVertices)
    let polygonRadius = radius / cos(theta)
    return RoundedPolygon(numVertices: numVertices, radius: polygonRadius, centerX: centerX, centerY: centerY,
                          rounding: CornerRounding(radius: radius))
  }

  public static func rectangle(width: Double = 2, height: Double = 2, rounding: CornerRounding = .unrounded,
                               perVertexRounding: [CornerRounding]? = nil,
                               centerX: Double = 0, centerY: Double = 0) -> RoundedPolygon {
    let left = centerX - width / 2, top = centerY - height / 2
    let right = centerX + width / 2, bottom = centerY + height / 2
    return RoundedPolygon(vertices: [right, bottom, left, bottom, left, top, right, top],
                          rounding: rounding, perVertexRounding: perVertexRounding,
                          centerX: centerX, centerY: centerY)
  }

  public static func star(numVerticesPerRadius: Int, radius: Double = 1, innerRadius: Double = 0.5,
                          rounding: CornerRounding = .unrounded, innerRounding: CornerRounding? = nil,
                          perVertexRounding: [CornerRounding]? = nil,
                          centerX: Double = 0, centerY: Double = 0) -> RoundedPolygon {
    precondition(radius > 0 && innerRadius > 0, "Star radii must both be greater than 0")
    precondition(innerRadius < radius, "innerRadius must be less than radius")
    var pvr = perVertexRounding
    if pvr == nil, let inner = innerRounding {
      pvr = (0..<numVerticesPerRadius).flatMap { _ in [rounding, inner] }
    }
    var verts: [Double] = []
    for i in 0..<numVerticesPerRadius {
      var v = ShapeMath.radialToCartesian(radius: radius, angleRadians: .pi / Double(numVerticesPerRadius) * 2 * Double(i))
      verts.append(v.x + centerX); verts.append(v.y + centerY)
      v = ShapeMath.radialToCartesian(radius: innerRadius, angleRadians: .pi / Double(numVerticesPerRadius) * Double(2 * i + 1))
      verts.append(v.x + centerX); verts.append(v.y + centerY)
    }
    return RoundedPolygon(vertices: verts, rounding: rounding, perVertexRounding: pvr, centerX: centerX, centerY: centerY)
  }

  public static func pill(width: Double = 2, height: Double = 1, smoothing: Double = 0,
                          centerX: Double = 0, centerY: Double = 0) -> RoundedPolygon {
    precondition(width > 0 && height > 0, "Pill shapes must have positive width and height")
    let wHalf = width / 2, hHalf = height / 2
    return RoundedPolygon(
      vertices: [wHalf + centerX, hHalf + centerY, -wHalf + centerX, hHalf + centerY,
                 -wHalf + centerX, -hHalf + centerY, wHalf + centerX, -hHalf + centerY],
      rounding: CornerRounding(radius: min(wHalf, hHalf), smoothing: smoothing),
      centerX: centerX, centerY: centerY
    )
  }
}

// MARK: - RoundedCorner

private final class RoundedCorner {
  let p0: M3EPoint, p1: M3EPoint, p2: M3EPoint
  let d1: M3EPoint, d2: M3EPoint
  let cornerRadius: Double
  let smoothing: Double
  let cosAngle: Double
  let sinAngle: Double
  let expectedRoundCut: Double
  var center = M3EPoint(0, 0)

  var expectedCut: Double { (1 + smoothing) * expectedRoundCut }

  init(_ p0: M3EPoint, _ p1: M3EPoint, _ p2: M3EPoint, _ rounding: CornerRounding?) {
    self.p0 = p0; self.p1 = p1; self.p2 = p2
    let v01 = p0 - p1, v21 = p2 - p1
    let d01 = v01.distance, d21 = v21.distance
    if d01 > 0 && d21 > 0 {
      d1 = v01 / d01
      d2 = v21 / d21
      cornerRadius = rounding?.radius ?? 0
      smoothing = rounding?.smoothing ?? 0
      cosAngle = d1.dot(d2)
      sinAngle = (1 - ShapeMath.square(cosAngle)).squareRoot()
      expectedRoundCut = sinAngle > 1e-3 ? cornerRadius * (cosAngle + 1) / sinAngle : 0
    } else {
      d1 = .zero; d2 = .zero
      cornerRadius = 0; smoothing = 0; cosAngle = 0; sinAngle = 0; expectedRoundCut = 0
    }
  }

  func getCubics(_ allowedCut0: Double, _ allowedCut1: Double) -> [Cubic] {
    let allowedCut = min(allowedCut0, allowedCut1)
    if expectedRoundCut < ShapeMath.distanceEpsilon || allowedCut < ShapeMath.distanceEpsilon ||
      cornerRadius < ShapeMath.distanceEpsilon {
      center = p1
      return [Cubic.straightLine(p1.x, p1.y, p1.x, p1.y)]
    }
    let actualRoundCut = min(allowedCut, expectedRoundCut)
    let actualSmoothing0 = calculateActualSmoothingValue(allowedCut0)
    let actualSmoothing1 = calculateActualSmoothingValue(allowedCut1)
    let actualR = cornerRadius * actualRoundCut / expectedRoundCut
    let centerDistance = (ShapeMath.square(actualR) + ShapeMath.square(actualRoundCut)).squareRoot()
    center = p1 + ((d1 + d2) / 2).direction * centerDistance
    let circleIntersection0 = p1 + d1 * actualRoundCut
    let circleIntersection2 = p1 + d2 * actualRoundCut
    let flanking0 = computeFlankingCurve(actualRoundCut, actualSmoothing0, p1, p0, circleIntersection0, circleIntersection2, center, actualR)
    let flanking2 = computeFlankingCurve(actualRoundCut, actualSmoothing1, p1, p2, circleIntersection2, circleIntersection0, center, actualR).reverse()
    return [
      flanking0,
      Cubic.circularArc(center.x, center.y, flanking0.anchor1X, flanking0.anchor1Y, flanking2.anchor0X, flanking2.anchor0Y),
      flanking2,
    ]
  }

  private func calculateActualSmoothingValue(_ allowedCut: Double) -> Double {
    if allowedCut > expectedCut { return smoothing }
    if allowedCut > expectedRoundCut {
      return smoothing * (allowedCut - expectedRoundCut) / (expectedCut - expectedRoundCut)
    }
    return 0
  }

  private func computeFlankingCurve(_ actualRoundCut: Double, _ actualSmoothingValues: Double,
                                    _ corner: M3EPoint, _ sideStart: M3EPoint,
                                    _ circleSegmentIntersection: M3EPoint, _ otherCircleSegmentIntersection: M3EPoint,
                                    _ circleCenter: M3EPoint, _ actualR: Double) -> Cubic {
    let sideDirection = (sideStart - corner).direction
    let curveStart = corner + sideDirection * actualRoundCut * (1 + actualSmoothingValues)
    let p = ShapeMath.interpolate(circleSegmentIntersection,
                                  (circleSegmentIntersection + otherCircleSegmentIntersection) / 2,
                                  actualSmoothingValues)
    let curveEnd = circleCenter + ShapeMath.directionVector(p.x - circleCenter.x, p.y - circleCenter.y) * actualR
    let circleTangent = (curveEnd - circleCenter).rotate90()
    let anchorEnd = lineIntersection(sideStart, sideDirection, curveEnd, circleTangent) ?? circleSegmentIntersection
    let anchorStart = (curveStart + anchorEnd * 2) / 3
    return Cubic(curveStart, anchorStart, anchorEnd, curveEnd)
  }

  private func lineIntersection(_ p0: M3EPoint, _ d0: M3EPoint, _ p1: M3EPoint, _ d1: M3EPoint) -> M3EPoint? {
    let rotatedD1 = d1.rotate90()
    let den = d0.dot(rotatedD1)
    if abs(den) < ShapeMath.distanceEpsilon { return nil }
    let num = (p1 - p0).dot(rotatedD1)
    if abs(den) < ShapeMath.distanceEpsilon * abs(num) { return nil }
    return p0 + d0 * (num / den)
  }
}
