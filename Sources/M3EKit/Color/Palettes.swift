// Swift port of Material Color Utilities palettes, contrast, dislike and temperature.
// Licensed under the Apache License, Version 2.0 (Copyright 2021–2025 Google LLC).
import Foundation

// MARK: - Tonal palette

final class TonalPalette {
  let hue: Double
  let chroma: Double
  let keyColor: Hct
  private var cache: [Double: Int] = [:]

  init(hue: Double, chroma: Double, keyColor: Hct) {
    self.hue = hue
    self.chroma = chroma
    self.keyColor = keyColor
  }

  static func fromInt(_ argb: Int) -> TonalPalette { fromHct(Hct(argb: argb)) }
  static func fromHct(_ hct: Hct) -> TonalPalette { TonalPalette(hue: hct.hue, chroma: hct.chroma, keyColor: hct) }
  static func fromHueAndChroma(_ hue: Double, _ chroma: Double) -> TonalPalette {
    TonalPalette(hue: hue, chroma: chroma, keyColor: KeyColor(hue: hue, requestedChroma: chroma).create())
  }

  func tone(_ tone: Double) -> Int {
    if let hit = cache[tone] { return hit }
    let argb: Int
    if tone == 99 && Hct.isYellow(hue) {
      argb = averageArgb(self.tone(98), self.tone(100))
    } else {
      argb = Hct.from(hue, chroma, tone).toInt()
    }
    cache[tone] = argb
    return argb
  }

  func getHct(_ tone: Double) -> Hct { Hct(argb: self.tone(tone)) }

  private func averageArgb(_ a: Int, _ b: Int) -> Int {
    let r = Int(MathUtils.jsRound(Double(((a >> 16) & 0xff) + ((b >> 16) & 0xff)) / 2))
    let g = Int(MathUtils.jsRound(Double(((a >> 8) & 0xff) + ((b >> 8) & 0xff)) / 2))
    let bl = Int(MathUtils.jsRound(Double((a & 0xff) + (b & 0xff)) / 2))
    return ColorUtils.argbFromRgb(r, g, bl)
  }
}

private final class KeyColor {
  let hue: Double
  let requestedChroma: Double
  private var chromaCache: [Double: Double] = [:]
  private let maxChromaValue = 200.0

  init(hue: Double, requestedChroma: Double) {
    self.hue = hue
    self.requestedChroma = requestedChroma
  }

  func create() -> Hct {
    let pivotTone = 50.0, step = 1.0, epsilon = 0.01
    var lower = 0.0, upper = 100.0
    while lower < upper {
      let mid = ((lower + upper) / 2).rounded(.down)
      let ascending = maxChroma(mid) < maxChroma(mid + step)
      let sufficient = maxChroma(mid) >= requestedChroma - epsilon
      if sufficient {
        if abs(lower - pivotTone) < abs(upper - pivotTone) {
          upper = mid
        } else {
          if lower == mid { return Hct.from(hue, requestedChroma, lower) }
          lower = mid
        }
      } else if ascending {
        lower = mid + step
      } else {
        upper = mid
      }
    }
    return Hct.from(hue, requestedChroma, lower)
  }

  private func maxChroma(_ tone: Double) -> Double {
    if let hit = chromaCache[tone] { return hit }
    let c = Hct.from(hue, maxChromaValue, tone).chroma
    chromaCache[tone] = c
    return c
  }
}

// MARK: - Contrast

enum Contrast {
  static func ratioOfTones(_ a: Double, _ b: Double) -> Double {
    ratioOfYs(ColorUtils.yFromLstar(MathUtils.clampDouble(0, 100, a)), ColorUtils.yFromLstar(MathUtils.clampDouble(0, 100, b)))
  }

  static func ratioOfYs(_ y1: Double, _ y2: Double) -> Double {
    let lighter = y1 > y2 ? y1 : y2
    let darker = lighter == y2 ? y1 : y2
    return (lighter + 5.0) / (darker + 5.0)
  }

  static func lighter(_ tone: Double, _ ratio: Double) -> Double {
    if tone < 0.0 || tone > 100.0 { return -1.0 }
    let darkY = ColorUtils.yFromLstar(tone)
    let lightY = ratio * (darkY + 5.0) - 5.0
    let real = ratioOfYs(lightY, darkY)
    if real < ratio && abs(real - ratio) > 0.04 { return -1 }
    let v = ColorUtils.lstarFromY(lightY) + 0.4
    return v < 0 || v > 100 ? -1 : v
  }

  static func darker(_ tone: Double, _ ratio: Double) -> Double {
    if tone < 0.0 || tone > 100.0 { return -1.0 }
    let lightY = ColorUtils.yFromLstar(tone)
    let darkY = ((lightY + 5.0) / ratio) - 5.0
    let real = ratioOfYs(lightY, darkY)
    if real < ratio && abs(real - ratio) > 0.04 { return -1 }
    let v = ColorUtils.lstarFromY(darkY) - 0.4
    return v < 0 || v > 100 ? -1 : v
  }

  static func lighterUnsafe(_ tone: Double, _ ratio: Double) -> Double {
    let s = lighter(tone, ratio)
    return s < 0.0 ? 100.0 : s
  }

  static func darkerUnsafe(_ tone: Double, _ ratio: Double) -> Double {
    let s = darker(tone, ratio)
    return s < 0.0 ? 0.0 : s
  }
}

// MARK: - Dislike analyzer

enum DislikeAnalyzer {
  static func isDisliked(_ hct: Hct) -> Bool {
    let hue = MathUtils.jsRound(hct.hue)
    return hue >= 90.0 && hue <= 111.0 && MathUtils.jsRound(hct.chroma) > 16.0 && MathUtils.jsRound(hct.tone) < 65.0
  }

  static func fixIfDisliked(_ hct: Hct) -> Hct {
    isDisliked(hct) ? Hct.from(hct.hue, hct.chroma, 70.0) : hct
  }
}

// MARK: - Temperature

/// Color temperature relative to all hues at the input's chroma and tone (for complements / analogous).
final class TemperatureCache {
  let input: Hct
  /// 361 colors, hue 0...360, at the input's chroma and tone; index 361 is the input itself.
  private lazy var all: [Hct] = {
    var h: [Hct] = []
    for hue in 0...360 { h.append(Hct.from(Double(hue), input.chroma, input.tone)) }
    h.append(input)
    return h
  }()
  private lazy var temps: [Double] = all.map(TemperatureCache.rawTemperature)
  /// Indices into `all`, coldest first (stable, like JS Array.sort).
  private lazy var byTemp: [Int] = all.indices.sorted { a, b in temps[a] == temps[b] ? a < b : temps[a] < temps[b] }

  init(_ input: Hct) { self.input = input }

  private var inputIndex: Int { 361 }
  private var warmest: Int { byTemp[byTemp.count - 1] }
  private var coldest: Int { byTemp[0] }

  private func relativeTemperature(_ i: Int) -> Double {
    let range = temps[warmest] - temps[coldest]
    if range == 0.0 { return 0.5 }
    return (temps[i] - temps[coldest]) / range
  }

  var complement: Hct {
    let coldestHue = all[coldest].hue, coldestTemp = temps[coldest]
    let warmestHue = all[warmest].hue, warmestTemp = temps[warmest]
    let range = warmestTemp - coldestTemp
    let startIsColdestToWarmest = Self.isBetween(input.hue, coldestHue, warmestHue)
    let startHue = startIsColdestToWarmest ? warmestHue : coldestHue
    let endHue = startIsColdestToWarmest ? coldestHue : warmestHue
    var smallestError = 1000.0
    var answer = Int(MathUtils.jsRound(input.hue))
    let complementRelativeTemp = 1.0 - relativeTemperature(inputIndex)
    var addend = 0.0
    while addend <= 360.0 {
      let hue = MathUtils.sanitizeDegreesDouble(startHue + addend)
      if Self.isBetween(hue, startHue, endHue) {
        let candidate = Int(MathUtils.jsRound(hue))
        let rel = (temps[candidate] - coldestTemp) / range
        let error = abs(complementRelativeTemp - rel)
        if error < smallestError {
          smallestError = error
          answer = candidate
        }
      }
      addend += 1.0
    }
    return all[answer]
  }

  func analogous(count: Int = 5, divisions: Int = 12) -> [Hct] {
    let startHue = Int(MathUtils.jsRound(input.hue))
    let startHct = all[startHue]
    var lastTemp = relativeTemperature(startHue)
    var allColors: [Hct] = [startHct]
    var absoluteTotal = 0.0
    for i in 0..<360 {
      let hue = MathUtils.sanitizeDegreesInt(startHue + i)
      let temp = relativeTemperature(hue)
      absoluteTotal += abs(temp - lastTemp)
      lastTemp = temp
    }
    var hueAddend = 1
    let tempStep = absoluteTotal / Double(divisions)
    var totalDelta = 0.0
    lastTemp = relativeTemperature(startHue)
    while allColors.count < divisions {
      let hue = MathUtils.sanitizeDegreesInt(startHue + hueAddend)
      let hct = all[hue]
      let temp = relativeTemperature(hue)
      totalDelta += abs(temp - lastTemp)
      var satisfied = totalDelta >= Double(allColors.count) * tempStep
      var indexAddend = 1
      while satisfied && allColors.count < divisions {
        allColors.append(hct)
        satisfied = totalDelta >= Double(allColors.count + indexAddend) * tempStep
        indexAddend += 1
      }
      lastTemp = temp
      hueAddend += 1
      if hueAddend > 360 {
        while allColors.count < divisions { allColors.append(hct) }
        break
      }
    }
    var answers: [Hct] = [input]
    let increase = Int((Double(count - 1) / 2.0).rounded(.down))
    for i in stride(from: 1, to: increase + 1, by: 1) {
      var index = 0 - i
      while index < 0 { index = allColors.count + index }
      if index >= allColors.count { index %= allColors.count }
      answers.insert(allColors[index], at: 0)
    }
    let decrease = count - increase - 1
    for i in stride(from: 1, to: decrease + 1, by: 1) {
      var index = i
      if index >= allColors.count { index %= allColors.count }
      answers.append(allColors[index])
    }
    return answers
  }

  static func isBetween(_ angle: Double, _ a: Double, _ b: Double) -> Bool {
    a < b ? (a <= angle && angle <= b) : (a <= angle || angle <= b)
  }

  static func rawTemperature(_ color: Hct) -> Double {
    let lab = ColorUtils.labFromArgb(color.toInt())
    let hue = MathUtils.sanitizeDegreesDouble(atan2(lab[2], lab[1]) * 180.0 / Double.pi)
    let chroma = (lab[1] * lab[1] + lab[2] * lab[2]).squareRoot()
    return -0.5 + 0.02 * pow(chroma, 1.07) * cos(MathUtils.sanitizeDegreesDouble(hue - 50.0) * Double.pi / 180.0)
  }
}

// MARK: - Contrast curve

struct ContrastCurve {
  let low, normal, medium, high: Double

  init(_ low: Double, _ normal: Double, _ medium: Double, _ high: Double) {
    self.low = low
    self.normal = normal
    self.medium = medium
    self.high = high
  }

  func get(_ level: Double) -> Double {
    if level <= -1.0 { return low }
    if level < 0.0 { return MathUtils.lerp(low, normal, (level - (-1)) / 1) }
    if level < 0.5 { return MathUtils.lerp(normal, medium, (level - 0) / 0.5) }
    if level < 1.0 { return MathUtils.lerp(medium, high, (level - 0.5) / 0.5) }
    return high
  }
}
