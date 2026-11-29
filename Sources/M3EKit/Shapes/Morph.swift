// Swift port of androidx.graphics.shapes.Morph, PolygonMeasure, FeatureMapping, FloatMapping
// Licensed under the Apache License, Version 2.0.

import Foundation

/// Interpolates between two RoundedPolygons.
public final class Morph {
  private let start: RoundedPolygon
  private let end: RoundedPolygon
  let morphMatch: [(Cubic, Cubic)]

  public init(_ start: RoundedPolygon, _ end: RoundedPolygon) {
    self.start = start
    self.end = end
    self.morphMatch = Morph.match(start, end)
  }

  public func calculateBounds(approximate: Bool = true) -> [Double] {
    let a = start.calculateBounds(approximate: approximate)
    let b = end.calculateBounds(approximate: approximate)
    return [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]
  }

  public func calculateMaxBounds() -> [Double] {
    let a = start.calculateMaxBounds()
    let b = end.calculateMaxBounds()
    return [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]
  }

  public func asCubics(_ progress: Double) -> [Cubic] {
    var out: [Cubic] = []
    out.reserveCapacity(morphMatch.count)
    var firstCubic: Cubic?
    var lastCubic: Cubic?
    for (a, b) in morphMatch {
      let cubic = Cubic.interpolate(a, b, progress)
      if firstCubic == nil { firstCubic = cubic }
      if let l = lastCubic { out.append(l) }
      lastCubic = cubic
    }
    if let l = lastCubic, let f = firstCubic {
      out.append(Cubic(l.anchor0X, l.anchor0Y, l.control0X, l.control0Y, l.control1X, l.control1Y, f.anchor0X, f.anchor0Y))
    }
    return out
  }

  static func match(_ p1: RoundedPolygon, _ p2: RoundedPolygon) -> [(Cubic, Cubic)] {
    let measured1 = MeasuredPolygon.measure(p1)
    let measured2 = MeasuredPolygon.measure(p2)
    let doubleMapper = featureMapper(measured1.features, measured2.features)
    let polygon2CutPoint = doubleMapper.map(0)

    let bs1 = measured1
    let bs2 = measured2.cutAndShift(polygon2CutPoint)

    var ret: [(Cubic, Cubic)] = []
    var i1 = 0, i2 = 0
    func get(_ m: MeasuredPolygon, _ i: Int) -> MeasuredCubic? { i < m.cubics.count ? m.cubics[i] : nil }
    var b1 = get(bs1, i1); i1 += 1
    var b2 = get(bs2, i2); i2 += 1
    while let c1 = b1, let c2 = b2 {
      let b1a = i1 == bs1.cubics.count ? 1.0 : c1.endOutlineProgress
      let b2a = i2 == bs2.cubics.count ? 1.0 :
        doubleMapper.mapBack(ShapeMath.positiveModulo(c2.endOutlineProgress + polygon2CutPoint, 1))
      let minb = min(b1a, b2a)

      let seg1: MeasuredCubic, newb1: MeasuredCubic?
      if b1a > minb + ShapeMath.angleEpsilon {
        (seg1, newb1) = c1.cutAtProgress(minb)
      } else {
        seg1 = c1; newb1 = get(bs1, i1); i1 += 1
      }
      let seg2: MeasuredCubic, newb2: MeasuredCubic?
      if b2a > minb + ShapeMath.angleEpsilon {
        (seg2, newb2) = c2.cutAtProgress(ShapeMath.positiveModulo(doubleMapper.map(minb) - polygon2CutPoint, 1))
      } else {
        seg2 = c2; newb2 = get(bs2, i2); i2 += 1
      }
      ret.append((seg1.cubic, seg2.cubic))
      b1 = newb1
      b2 = newb2
    }
    precondition(b1 == nil && b2 == nil, "Expected both Polygon's Cubic to be fully matched")
    return ret
  }
}

// MARK: - PolygonMeasure

final class MeasuredCubic {
  let cubic: Cubic
  private(set) var startOutlineProgress: Double
  private(set) var endOutlineProgress: Double
  let measuredSize: Double

  init(_ cubic: Cubic, _ start: Double, _ end: Double) {
    precondition(end >= start, "endOutlineProgress is expected to be equal or greater than startOutlineProgress")
    self.cubic = cubic
    self.startOutlineProgress = start
    self.endOutlineProgress = end
    self.measuredSize = LengthMeasurer.measureCubic(cubic)
  }

  func updateProgressRange(start: Double? = nil, end: Double? = nil) {
    let s = start ?? startOutlineProgress
    let e = end ?? endOutlineProgress
    precondition(e >= s)
    startOutlineProgress = s
    endOutlineProgress = e
  }

  func cutAtProgress(_ cutOutlineProgress: Double) -> (MeasuredCubic, MeasuredCubic) {
    let bounded = min(max(cutOutlineProgress, startOutlineProgress), endOutlineProgress)
    let outlineProgressSize = endOutlineProgress - startOutlineProgress
    let progressFromStart = bounded - startOutlineProgress
    let relativeProgress = progressFromStart / outlineProgressSize
    let t = LengthMeasurer.findCubicCutPoint(cubic, relativeProgress * measuredSize)
    precondition(t >= 0 && t <= 1, "Cubic cut point is expected to be between 0 and 1")
    let (c1, c2) = cubic.split(t)
    return (MeasuredCubic(c1, startOutlineProgress, bounded), MeasuredCubic(c2, bounded, endOutlineProgress))
  }
}

struct ProgressableFeature {
  let progress: Double
  let feature: Feature
}

final class MeasuredPolygon {
  let cubics: [MeasuredCubic]
  let features: [ProgressableFeature]

  private init(features: [ProgressableFeature], cubics: [Cubic], outlineProgress: [Double]) {
    precondition(outlineProgress.count == cubics.count + 1, "Outline progress size is expected to be the cubics size + 1")
    precondition(outlineProgress.first == 0, "First outline progress value is expected to be zero")
    precondition(outlineProgress.last == 1, "Last outline progress value is expected to be one")
    self.features = features
    var measured: [MeasuredCubic] = []
    var startOutlineProgress = 0.0
    for index in cubics.indices {
      if outlineProgress[index + 1] - outlineProgress[index] > ShapeMath.distanceEpsilon {
        measured.append(MeasuredCubic(cubics[index], startOutlineProgress, outlineProgress[index + 1]))
        startOutlineProgress = outlineProgress[index + 1]
      }
    }
    measured[measured.count - 1].updateProgressRange(end: 1)
    self.cubics = measured
  }

  func cutAndShift(_ cuttingPoint: Double) -> MeasuredPolygon {
    precondition(cuttingPoint >= 0 && cuttingPoint <= 1, "Cutting point is expected to be between 0 and 1")
    if cuttingPoint < ShapeMath.distanceEpsilon { return self }
    let targetIndex = cubics.firstIndex { cuttingPoint >= $0.startOutlineProgress && cuttingPoint <= $0.endOutlineProgress }!
    let target = cubics[targetIndex]
    let (b1, b2) = target.cutAtProgress(cuttingPoint)
    var retCubics: [Cubic] = [b2.cubic]
    for i in 1..<cubics.count {
      retCubics.append(cubics[(i + targetIndex) % cubics.count].cubic)
    }
    retCubics.append(b1.cubic)

    var retOutlineProgress: [Double] = []
    for index in 0..<(cubics.count + 2) {
      if index == 0 {
        retOutlineProgress.append(0)
      } else if index == cubics.count + 1 {
        retOutlineProgress.append(1)
      } else {
        let cubicIndex = (targetIndex + index - 1) % cubics.count
        retOutlineProgress.append(ShapeMath.positiveModulo(cubics[cubicIndex].endOutlineProgress - cuttingPoint, 1))
      }
    }
    let newFeatures = features.map {
      ProgressableFeature(progress: ShapeMath.positiveModulo($0.progress - cuttingPoint, 1), feature: $0.feature)
    }
    return MeasuredPolygon(features: newFeatures, cubics: retCubics, outlineProgress: retOutlineProgress)
  }

  static func measure(_ polygon: RoundedPolygon) -> MeasuredPolygon {
    var cubics: [Cubic] = []
    var featureToCubic: [(Feature, Int)] = []
    for feature in polygon.features {
      for (cubicIndex, cubic) in feature.cubics.enumerated() {
        if feature.isCorner && cubicIndex == feature.cubics.count / 2 {
          featureToCubic.append((feature, cubics.count))
        }
        cubics.append(cubic)
      }
    }
    var measures: [Double] = [0]
    for cubic in cubics {
      let m = LengthMeasurer.measureCubic(cubic)
      precondition(m >= 0, "Measured cubic is expected to be greater or equal to zero")
      measures.append(measures.last! + m)
    }
    let total = measures.last!
    let outlineProgress = measures.map { $0 / total }
    let features = featureToCubic.map { (f, ix) in
      ProgressableFeature(progress: ShapeMath.positiveModulo((outlineProgress[ix] + outlineProgress[ix + 1]) / 2, 1), feature: f)
    }
    return MeasuredPolygon(features: features, cubics: cubics, outlineProgress: outlineProgress)
  }
}

enum LengthMeasurer {
  private static let segments = 3

  static func measureCubic(_ c: Cubic) -> Double { closestProgressTo(c, .infinity).1 }
  static func findCubicCutPoint(_ c: Cubic, _ m: Double) -> Double { closestProgressTo(c, m).0 }

  private static func closestProgressTo(_ cubic: Cubic, _ threshold: Double) -> (Double, Double) {
    var total = 0.0
    var remainder = threshold
    var prev = M3EPoint(cubic.anchor0X, cubic.anchor0Y)
    for i in 1...segments {
      let progress = Double(i) / Double(segments)
      let point = cubic.pointOnCurve(progress)
      let segment = (point - prev).distance
      if segment >= remainder {
        return (progress - (1.0 - remainder / segment) / Double(segments), threshold)
      }
      remainder -= segment
      total += segment
      prev = point
    }
    return (1.0, total)
  }
}

// MARK: - FeatureMapping / FloatMapping

struct DoubleMapper {
  private let sourceValues: [Double]
  private let targetValues: [Double]

  init(_ mappings: [(Double, Double)]) {
    sourceValues = mappings.map { $0.0 }
    targetValues = mappings.map { $0.1 }
    DoubleMapper.validateProgress(sourceValues)
    DoubleMapper.validateProgress(targetValues)
  }

  func map(_ x: Double) -> Double { DoubleMapper.linearMap(sourceValues, targetValues, x) }
  func mapBack(_ x: Double) -> Double { DoubleMapper.linearMap(targetValues, sourceValues, x) }

  static func linearMap(_ xValues: [Double], _ yValues: [Double], _ x: Double) -> Double {
    precondition(x >= 0 && x <= 1, "Invalid progress: \(x)")
    let segmentStartIndex = xValues.indices.first {
      ShapeMath.progressInRange(x, xValues[$0], xValues[($0 + 1) % xValues.count])
    }!
    let segmentEndIndex = (segmentStartIndex + 1) % xValues.count
    let segmentSizeX = ShapeMath.positiveModulo(xValues[segmentEndIndex] - xValues[segmentStartIndex], 1)
    let segmentSizeY = ShapeMath.positiveModulo(yValues[segmentEndIndex] - yValues[segmentStartIndex], 1)
    let positionInSegment = segmentSizeX < 0.001 ? 0.5 :
      ShapeMath.positiveModulo(x - xValues[segmentStartIndex], 1) / segmentSizeX
    return ShapeMath.positiveModulo(yValues[segmentStartIndex] + segmentSizeY * positionInSegment, 1)
  }

  static func validateProgress(_ p: [Double]) {
    var prev = p.last!
    var wraps = 0
    for curr in p {
      precondition(curr >= 0 && curr < 1, "FloatMapping - Progress outside of range")
      precondition(ShapeMath.progressDistance(curr, prev) > ShapeMath.distanceEpsilon, "FloatMapping - Progress repeats a value")
      if curr < prev {
        wraps += 1
        precondition(wraps <= 1, "FloatMapping - Progress wraps more than once")
      }
      prev = curr
    }
  }
}

private func featureRepresentativePoint(_ f: Feature) -> M3EPoint {
  M3EPoint((f.cubics.first!.anchor0X + f.cubics.last!.anchor1X) / 2,
           (f.cubics.first!.anchor0Y + f.cubics.last!.anchor1Y) / 2)
}

private func featureDistSquared(_ f1: Feature, _ f2: Feature) -> Double {
  if f1.isCorner && f2.isCorner && f1.convex != f2.convex {
    return .greatestFiniteMagnitude
  }
  return (featureRepresentativePoint(f1) - featureRepresentativePoint(f2)).distanceSquared
}

func featureMapper(_ features1: [ProgressableFeature], _ features2: [ProgressableFeature]) -> DoubleMapper {
  let filtered1 = features1.enumerated().filter { $0.element.feature.isCorner }
  let filtered2 = features2.enumerated().filter { $0.element.feature.isCorner }

  struct DistanceVertex { let distance: Double; let i1: Int; let f1: ProgressableFeature; let i2: Int; let f2: ProgressableFeature }
  var list: [DistanceVertex] = []
  for (i1, f1) in filtered1 {
    for (i2, f2) in filtered2 {
      let d = featureDistSquared(f1.feature, f2.feature)
      if d != .greatestFiniteMagnitude { list.append(DistanceVertex(distance: d, i1: i1, f1: f1, i2: i2, f2: f2)) }
    }
  }
  // Kotlin's sortedBy is stable.
  list = list.enumerated().sorted { a, b in
    a.element.distance == b.element.distance ? a.offset < b.offset : a.element.distance < b.element.distance
  }.map { $0.element }

  let mapping: [(Double, Double)]
  if list.isEmpty {
    mapping = [(0, 0), (0.5, 0.5)]
  } else if list.count == 1 {
    let f1 = list[0].f1.progress, f2 = list[0].f2.progress
    mapping = [(f1, f2), ((f1 + 0.5).truncatingRemainder(dividingBy: 1), (f2 + 0.5).truncatingRemainder(dividingBy: 1))]
  } else {
    var m: [(Double, Double)] = []
    var usedF1 = Set<Int>(), usedF2 = Set<Int>()
    for dv in list {
      if usedF1.contains(dv.i1) || usedF2.contains(dv.i2) { continue }
      // binarySearchBy(f1.progress) { it.first }
      var lo = 0, hi = m.count - 1, found = false
      while lo <= hi {
        let mid = (lo + hi) >> 1
        if m[mid].0 < dv.f1.progress { lo = mid + 1 } else if m[mid].0 > dv.f1.progress { hi = mid - 1 } else { found = true; break }
      }
      precondition(!found, "There can't be two features with the same progress")
      let insertionIndex = lo
      let n = m.count
      if n >= 1 {
        let (before1, before2) = m[(insertionIndex + n - 1) % n]
        let (after1, after2) = m[insertionIndex % n]
        if ShapeMath.progressDistance(dv.f1.progress, before1) < ShapeMath.distanceEpsilon ||
          ShapeMath.progressDistance(dv.f1.progress, after1) < ShapeMath.distanceEpsilon ||
          ShapeMath.progressDistance(dv.f2.progress, before2) < ShapeMath.distanceEpsilon ||
          ShapeMath.progressDistance(dv.f2.progress, after2) < ShapeMath.distanceEpsilon {
          continue
        }
        if n > 1 && !ShapeMath.progressInRange(dv.f2.progress, before2, after2) { continue }
      }
      m.insert((dv.f1.progress, dv.f2.progress), at: insertionIndex)
      usedF1.insert(dv.i1)
      usedF2.insert(dv.i2)
    }
    mapping = m
  }
  return DoubleMapper(mapping)
}
