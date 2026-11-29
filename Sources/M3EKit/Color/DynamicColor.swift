// Swift port of Material Color Utilities dynamic color: DynamicColor, DynamicScheme, the palette
// delegates and the 2021 / 2025 color specs (@material/material-color-utilities 0.4.0).
// Licensed under the Apache License, Version 2.0 (Copyright 2021–2025 Google LLC).
import Foundation

enum MCUVariant { case monochrome, neutral, tonalSpot, vibrant, expressive, fidelity, content, rainbow, fruitSalad }
enum MCUSpecVersion { case v2021, v2025 }
enum MCUPlatform { case phone, watch }

enum TonePolarity { case darker, lighter, nearer, farther, relativeDarker, relativeLighter }
enum DeltaConstraint { case exact, nearer, farther }

struct ToneDeltaPair {
  let roleA: DynamicColor
  let roleB: DynamicColor
  let delta: Double
  let polarity: TonePolarity
  let stayTogether: Bool
  let constraint: DeltaConstraint

  init(_ a: DynamicColor, _ b: DynamicColor, _ delta: Double, _ polarity: TonePolarity, _ stayTogether: Bool,
       _ constraint: DeltaConstraint = .exact) {
    roleA = a
    roleB = b
    self.delta = delta
    self.polarity = polarity
    self.stayTogether = stayTogether
    self.constraint = constraint
  }
}

typealias SchemeFn<T> = (DynamicScheme) -> T

// MARK: - DynamicColor

final class DynamicColor {
  let name: String
  let palette: SchemeFn<TonalPalette>
  let tone: SchemeFn<Double>
  let isBackground: Bool
  let chromaMultiplier: SchemeFn<Double>?
  let background: SchemeFn<DynamicColor?>?
  let secondBackground: SchemeFn<DynamicColor?>?
  let contrastCurve: SchemeFn<ContrastCurve?>?
  let toneDeltaPair: SchemeFn<ToneDeltaPair?>?

  init(name: String, palette: @escaping SchemeFn<TonalPalette>, tone: @escaping SchemeFn<Double>, isBackground: Bool,
       chromaMultiplier: SchemeFn<Double>?, background: SchemeFn<DynamicColor?>?, secondBackground: SchemeFn<DynamicColor?>?,
       contrastCurve: SchemeFn<ContrastCurve?>?, toneDeltaPair: SchemeFn<ToneDeltaPair?>?) {
    self.name = name
    self.palette = palette
    self.tone = tone
    self.isBackground = isBackground
    self.chromaMultiplier = chromaMultiplier
    self.background = background
    self.secondBackground = secondBackground
    self.contrastCurve = contrastCurve
    self.toneDeltaPair = toneDeltaPair
  }

  static func fromPalette(name: String, palette: @escaping SchemeFn<TonalPalette>, tone: SchemeFn<Double>? = nil,
                          isBackground: Bool = false, chromaMultiplier: SchemeFn<Double>? = nil,
                          background: SchemeFn<DynamicColor?>? = nil, secondBackground: SchemeFn<DynamicColor?>? = nil,
                          contrastCurve: SchemeFn<ContrastCurve?>? = nil, toneDeltaPair: SchemeFn<ToneDeltaPair?>? = nil) -> DynamicColor {
    DynamicColor(name: name, palette: palette, tone: tone ?? initialToneFromBackground(background),
                 isBackground: isBackground, chromaMultiplier: chromaMultiplier, background: background,
                 secondBackground: secondBackground, contrastCurve: contrastCurve, toneDeltaPair: toneDeltaPair)
  }

  static func initialToneFromBackground(_ background: SchemeFn<DynamicColor?>?) -> SchemeFn<Double> {
    guard let background else { return { _ in 50 } }
    return { s in background(s)?.getTone(s) ?? 50 }
  }

  func clone(name: String? = nil, tone: SchemeFn<Double>? = nil) -> DynamicColor {
    DynamicColor(name: name ?? self.name, palette: palette, tone: tone ?? self.tone, isBackground: isBackground,
                 chromaMultiplier: chromaMultiplier, background: background, secondBackground: secondBackground,
                 contrastCurve: contrastCurve, toneDeltaPair: toneDeltaPair)
  }

  func getArgb(_ s: DynamicScheme) -> Int { getHct(s).toInt() }

  func getHct(_ s: DynamicScheme) -> Hct {
    switch s.specVersion {
    case .v2025:
      let p = palette(s)
      let t = getTone(s)
      return Hct.from(p.hue, p.chroma * (chromaMultiplier?(s) ?? 1), t)
    case .v2021:
      return palette(s).getHct(getTone(s))
    }
  }

  func getTone(_ s: DynamicScheme) -> Double {
    s.specVersion == .v2025 ? getTone2025(s) : getTone2021(s)
  }

  // MARK: Static helpers

  static func foregroundTone(_ bgTone: Double, _ ratio: Double) -> Double {
    let lighterTone = Contrast.lighterUnsafe(bgTone, ratio)
    let darkerTone = Contrast.darkerUnsafe(bgTone, ratio)
    let lighterRatio = Contrast.ratioOfTones(lighterTone, bgTone)
    let darkerRatio = Contrast.ratioOfTones(darkerTone, bgTone)
    if tonePrefersLightForeground(bgTone) {
      let negligible = abs(lighterRatio - darkerRatio) < 0.1 && lighterRatio < ratio && darkerRatio < ratio
      return lighterRatio >= ratio || lighterRatio >= darkerRatio || negligible ? lighterTone : darkerTone
    } else {
      return darkerRatio >= ratio || darkerRatio >= lighterRatio ? darkerTone : lighterTone
    }
  }

  static func tonePrefersLightForeground(_ tone: Double) -> Bool { MathUtils.jsRound(tone) < 60.0 }
  static func toneAllowsLightForeground(_ tone: Double) -> Bool { MathUtils.jsRound(tone) <= 49.0 }

  // MARK: 2021 tone resolution

  private func getTone2021(_ s: DynamicScheme) -> Double {
    let decreasingContrast = s.contrastLevel < 0
    if let pair = toneDeltaPair?(s) {
      let aIsNearer = pair.polarity == .nearer || (pair.polarity == .lighter && !s.isDark) || (pair.polarity == .darker && s.isDark)
      let nearer = aIsNearer ? pair.roleA : pair.roleB
      let farther = aIsNearer ? pair.roleB : pair.roleA
      let amNearer = name == nearer.name
      let expansionDir: Double = s.isDark ? 1 : -1
      var nTone = nearer.tone(s)
      var fTone = farther.tone(s)
      if background != nil, let nCurveFn = nearer.contrastCurve, let fCurveFn = farther.contrastCurve,
         let bg = background?(s), let nCurve = nCurveFn(s), let fCurve = fCurveFn(s) {
        let bgTone = bg.getTone(s)
        let nContrast = nCurve.get(s.contrastLevel)
        let fContrast = fCurve.get(s.contrastLevel)
        if Contrast.ratioOfTones(bgTone, nTone) < nContrast { nTone = Self.foregroundTone(bgTone, nContrast) }
        if Contrast.ratioOfTones(bgTone, fTone) < fContrast { fTone = Self.foregroundTone(bgTone, fContrast) }
        if decreasingContrast {
          nTone = Self.foregroundTone(bgTone, nContrast)
          fTone = Self.foregroundTone(bgTone, fContrast)
        }
      }
      if (fTone - nTone) * expansionDir < pair.delta {
        fTone = MathUtils.clampDouble(0, 100, nTone + pair.delta * expansionDir)
        if !((fTone - nTone) * expansionDir >= pair.delta) {
          nTone = MathUtils.clampDouble(0, 100, fTone - pair.delta * expansionDir)
        }
      }
      if 50 <= nTone && nTone < 60 {
        if expansionDir > 0 {
          nTone = 60
          fTone = max(fTone, nTone + pair.delta * expansionDir)
        } else {
          nTone = 49
          fTone = min(fTone, nTone + pair.delta * expansionDir)
        }
      } else if 50 <= fTone && fTone < 60 {
        if pair.stayTogether {
          if expansionDir > 0 {
            nTone = 60
            fTone = max(fTone, nTone + pair.delta * expansionDir)
          } else {
            nTone = 49
            fTone = min(fTone, nTone + pair.delta * expansionDir)
          }
        } else {
          fTone = expansionDir > 0 ? 60 : 49
        }
      }
      return amNearer ? nTone : fTone
    }

    var answer = tone(s)
    guard let bg = background?(s), let curve = contrastCurve?(s) else { return answer }
    let bgTone = bg.getTone(s)
    let desired = curve.get(s.contrastLevel)
    if Contrast.ratioOfTones(bgTone, answer) < desired { answer = Self.foregroundTone(bgTone, desired) }
    if decreasingContrast { answer = Self.foregroundTone(bgTone, desired) }
    if isBackground && 50 <= answer && answer < 60 {
      answer = Contrast.ratioOfTones(49, bgTone) >= desired ? 49 : 60
    }
    return resolveSecondBackground(s, answer: answer, bgTone1: bgTone, desired: desired)
  }

  // MARK: 2025 tone resolution

  private func getTone2025(_ s: DynamicScheme) -> Double {
    if let pair = toneDeltaPair?(s) {
      let absoluteDelta = pair.polarity == .darker || (pair.polarity == .relativeLighter && s.isDark)
        || (pair.polarity == .relativeDarker && !s.isDark) ? -pair.delta : pair.delta
      let amRoleA = name == pair.roleA.name
      let selfRole = amRoleA ? pair.roleA : pair.roleB
      let refRole = amRoleA ? pair.roleB : pair.roleA
      var selfTone = selfRole.tone(s)
      let refTone = refRole.getTone(s)
      let relativeDelta = absoluteDelta * (amRoleA ? 1 : -1)
      switch pair.constraint {
      case .exact:
        selfTone = MathUtils.clampDouble(0, 100, refTone + relativeDelta)
      case .nearer:
        if relativeDelta > 0 {
          selfTone = MathUtils.clampDouble(0, 100, MathUtils.clampDouble(refTone, refTone + relativeDelta, selfTone))
        } else {
          selfTone = MathUtils.clampDouble(0, 100, MathUtils.clampDouble(refTone + relativeDelta, refTone, selfTone))
        }
      case .farther:
        if relativeDelta > 0 {
          selfTone = MathUtils.clampDouble(refTone + relativeDelta, 100, selfTone)
        } else {
          selfTone = MathUtils.clampDouble(0, refTone + relativeDelta, selfTone)
        }
      }
      if let bg = background?(s), let curve = contrastCurve?(s) {
        let bgTone = bg.getTone(s)
        let c = curve.get(s.contrastLevel)
        selfTone = Contrast.ratioOfTones(bgTone, selfTone) >= c && s.contrastLevel >= 0 ? selfTone : Self.foregroundTone(bgTone, c)
      }
      if isBackground && !name.hasSuffix("_fixed_dim") {
        selfTone = selfTone >= 57 ? MathUtils.clampDouble(65, 100, selfTone) : MathUtils.clampDouble(0, 49, selfTone)
      }
      return selfTone
    }

    var answer = tone(s)
    guard let bg = background?(s), let curve = contrastCurve?(s) else { return answer }
    let bgTone = bg.getTone(s)
    let desired = curve.get(s.contrastLevel)
    answer = Contrast.ratioOfTones(bgTone, answer) >= desired && s.contrastLevel >= 0 ? answer : Self.foregroundTone(bgTone, desired)
    if isBackground && !name.hasSuffix("_fixed_dim") {
      answer = answer >= 57 ? MathUtils.clampDouble(65, 100, answer) : MathUtils.clampDouble(0, 49, answer)
    }
    return resolveSecondBackground(s, answer: answer, bgTone1: bgTone, desired: desired)
  }

  private func resolveSecondBackground(_ s: DynamicScheme, answer: Double, bgTone1: Double, desired: Double) -> Double {
    guard let bg2 = secondBackground?(s) else { return answer }
    let bgTone2 = bg2.getTone(s)
    let upper = max(bgTone1, bgTone2), lower = min(bgTone1, bgTone2)
    if Contrast.ratioOfTones(upper, answer) >= desired && Contrast.ratioOfTones(lower, answer) >= desired { return answer }
    let lightOption = Contrast.lighter(upper, desired)
    let darkOption = Contrast.darker(lower, desired)
    var available: [Double] = []
    if lightOption != -1 { available.append(lightOption) }
    if darkOption != -1 { available.append(darkOption) }
    if Self.tonePrefersLightForeground(bgTone1) || Self.tonePrefersLightForeground(bgTone2) {
      return lightOption < 0 ? 100 : lightOption
    }
    if available.count == 1 { return available[0] }
    return darkOption < 0 ? 0 : darkOption
  }
}

/// Uses `extended` when the scheme's spec version is `version`, otherwise `original`.
func extendSpecVersion(_ original: DynamicColor, _ version: MCUSpecVersion, _ extended: DynamicColor) -> DynamicColor {
  func pick(_ s: DynamicScheme) -> DynamicColor { s.specVersion == version ? extended : original }
  return DynamicColor.fromPalette(
    name: original.name,
    palette: { pick($0).palette($0) },
    tone: { pick($0).tone($0) },
    isBackground: original.isBackground,
    chromaMultiplier: { s in pick(s).chromaMultiplier?(s) ?? 1 },
    background: { s in pick(s).background?(s) ?? nil },
    secondBackground: { s in pick(s).secondBackground?(s) ?? nil },
    contrastCurve: { s in pick(s).contrastCurve?(s) ?? nil },
    toneDeltaPair: { s in pick(s).toneDeltaPair?(s) ?? nil }
  )
}

// MARK: - DynamicScheme

final class DynamicScheme {
  let sourceColorHct: Hct
  let variant: MCUVariant
  let contrastLevel: Double
  let isDark: Bool
  let platform: MCUPlatform
  let specVersion: MCUSpecVersion
  let primaryPalette: TonalPalette
  let secondaryPalette: TonalPalette
  let tertiaryPalette: TonalPalette
  let neutralPalette: TonalPalette
  let neutralVariantPalette: TonalPalette
  let errorPalette: TonalPalette

  init(sourceColorHct: Hct, variant: MCUVariant, contrastLevel: Double, isDark: Bool,
       platform: MCUPlatform = .phone, specVersion: MCUSpecVersion = .v2021) {
    self.sourceColorHct = sourceColorHct
    self.variant = variant
    self.contrastLevel = contrastLevel
    self.isDark = isDark
    self.platform = platform
    switch variant {
    case .expressive, .vibrant, .tonalSpot, .neutral: self.specVersion = specVersion
    default: self.specVersion = .v2021
    }
    let p = SchemePalettes(spec: self.specVersion, variant: variant, source: sourceColorHct, isDark: isDark, platform: platform)
    primaryPalette = p.primary()
    secondaryPalette = p.secondary()
    tertiaryPalette = p.tertiary()
    neutralPalette = p.neutral()
    neutralVariantPalette = p.neutralVariant()
    errorPalette = p.error() ?? TonalPalette.fromHueAndChroma(25.0, 84.0)
  }

  /// A copy with different dark / contrast settings that keeps this scheme's palettes
  /// (what `Object.assign({}, s, {...})` does in the JS spec).
  private init(copying s: DynamicScheme, isDark: Bool, contrastLevel: Double) {
    sourceColorHct = s.sourceColorHct
    variant = s.variant
    self.contrastLevel = contrastLevel
    self.isDark = isDark
    platform = s.platform
    specVersion = s.specVersion
    primaryPalette = s.primaryPalette
    secondaryPalette = s.secondaryPalette
    tertiaryPalette = s.tertiaryPalette
    neutralPalette = s.neutralPalette
    neutralVariantPalette = s.neutralVariantPalette
    errorPalette = s.errorPalette
  }

  func copy(isDark: Bool, contrastLevel: Double) -> DynamicScheme {
    DynamicScheme(copying: self, isDark: isDark, contrastLevel: contrastLevel)
  }

  static func getPiecewiseHue(_ source: Hct, _ breakpoints: [Double], _ hues: [Double]) -> Double {
    let size = min(breakpoints.count - 1, hues.count)
    let h = source.hue
    for i in 0..<max(size, 0) where h >= breakpoints[i] && h < breakpoints[i + 1] {
      return MathUtils.sanitizeDegreesDouble(hues[i])
    }
    return h
  }

  static func getRotatedHue(_ source: Hct, _ breakpoints: [Double], _ rotations: [Double]) -> Double {
    var rotation = getPiecewiseHue(source, breakpoints, rotations)
    if min(breakpoints.count - 1, rotations.count) <= 0 { rotation = 0 }
    return MathUtils.sanitizeDegreesDouble(source.hue + rotation)
  }
}

/// Palette choices per variant (DynamicSchemePalettesDelegateImpl2021 / 2025).
private struct SchemePalettes {
  let spec: MCUSpecVersion
  let variant: MCUVariant
  let source: Hct
  let isDark: Bool
  let platform: MCUPlatform

  private var phone: Bool { platform == .phone }
  private func hc(_ h: Double, _ c: Double) -> TonalPalette { TonalPalette.fromHueAndChroma(h, c) }

  func primary() -> TonalPalette {
    if spec == .v2025 {
      switch variant {
      case .neutral: return hc(source.hue, phone ? (Hct.isBlue(source.hue) ? 12 : 8) : (Hct.isBlue(source.hue) ? 16 : 12))
      case .tonalSpot: return hc(source.hue, phone && isDark ? 26 : 32)
      case .expressive: return hc(source.hue, phone ? (isDark ? 36 : 48) : 40)
      case .vibrant: return hc(source.hue, phone ? 74 : 56)
      default: break
      }
    }
    switch variant {
    case .content, .fidelity: return hc(source.hue, source.chroma)
    case .fruitSalad: return hc(MathUtils.sanitizeDegreesDouble(source.hue - 50.0), 48.0)
    case .monochrome: return hc(source.hue, 0.0)
    case .neutral: return hc(source.hue, 12.0)
    case .rainbow: return hc(source.hue, 48.0)
    case .tonalSpot: return hc(source.hue, 36.0)
    case .expressive: return hc(MathUtils.sanitizeDegreesDouble(source.hue + 240), 40)
    case .vibrant: return hc(source.hue, 200.0)
    }
  }

  func secondary() -> TonalPalette {
    if spec == .v2025 {
      switch variant {
      case .neutral: return hc(source.hue, phone ? (Hct.isBlue(source.hue) ? 6 : 4) : (Hct.isBlue(source.hue) ? 10 : 6))
      case .tonalSpot: return hc(source.hue, 16)
      case .expressive:
        return hc(DynamicScheme.getRotatedHue(source, [0, 105, 140, 204, 253, 278, 300, 333, 360],
                                              [-160, 155, -100, 96, -96, -156, -165, -160]), phone ? (isDark ? 16 : 24) : 24)
      case .vibrant:
        return hc(DynamicScheme.getRotatedHue(source, [0, 38, 105, 140, 333, 360], [-14, 10, -14, 10, -14]), phone ? 56 : 36)
      default: break
      }
    }
    switch variant {
    case .content, .fidelity: return hc(source.hue, max(source.chroma - 32.0, source.chroma * 0.5))
    case .fruitSalad: return hc(MathUtils.sanitizeDegreesDouble(source.hue - 50.0), 36.0)
    case .monochrome: return hc(source.hue, 0.0)
    case .neutral: return hc(source.hue, 8.0)
    case .rainbow, .tonalSpot: return hc(source.hue, 16.0)
    case .expressive:
      return hc(DynamicScheme.getRotatedHue(source, [0, 21, 51, 121, 151, 191, 271, 321, 360], [45, 95, 45, 20, 45, 90, 45, 45, 45]), 24.0)
    case .vibrant:
      return hc(DynamicScheme.getRotatedHue(source, [0, 41, 61, 101, 131, 181, 251, 301, 360], [18, 15, 10, 12, 15, 18, 15, 12, 12]), 24.0)
    }
  }

  func tertiary() -> TonalPalette {
    if spec == .v2025 {
      switch variant {
      case .neutral:
        return hc(DynamicScheme.getRotatedHue(source, [0, 38, 105, 161, 204, 278, 333, 360], [-32, 26, 10, -39, 24, -15, -32]), phone ? 20 : 36)
      case .tonalSpot:
        return hc(DynamicScheme.getRotatedHue(source, [0, 20, 71, 161, 333, 360], [-40, 48, -32, 40, -32]), phone ? 28 : 32)
      case .expressive:
        return hc(DynamicScheme.getRotatedHue(source, [0, 105, 140, 204, 253, 278, 300, 333, 360],
                                              [-165, 160, -105, 101, -101, -160, -170, -165]), 48)
      case .vibrant:
        return hc(DynamicScheme.getRotatedHue(source, [0, 38, 71, 105, 140, 161, 253, 333, 360],
                                              [-72, 35, 24, -24, 62, 50, 62, -72]), 56)
      default: break
      }
    }
    switch variant {
    case .content: return TonalPalette.fromHct(DislikeAnalyzer.fixIfDisliked(TemperatureCache(source).analogous(count: 3, divisions: 6)[2]))
    case .fidelity: return TonalPalette.fromHct(DislikeAnalyzer.fixIfDisliked(TemperatureCache(source).complement))
    case .fruitSalad: return hc(source.hue, 36.0)
    case .monochrome: return hc(source.hue, 0.0)
    case .neutral: return hc(source.hue, 16.0)
    case .rainbow, .tonalSpot: return hc(MathUtils.sanitizeDegreesDouble(source.hue + 60.0), 24.0)
    case .expressive:
      return hc(DynamicScheme.getRotatedHue(source, [0, 21, 51, 121, 151, 191, 271, 321, 360], [120, 120, 20, 45, 20, 15, 20, 120, 120]), 32.0)
    case .vibrant:
      return hc(DynamicScheme.getRotatedHue(source, [0, 41, 61, 101, 131, 181, 251, 301, 360], [35, 30, 20, 25, 30, 35, 30, 25, 25]), 32.0)
    }
  }

  private var expressiveNeutralHue: Double {
    DynamicScheme.getRotatedHue(source, [0, 71, 124, 253, 278, 300, 360], [10, 0, 10, 0, 10, 0])
  }
  private var expressiveNeutralChroma: Double {
    phone ? (isDark ? (Hct.isYellow(expressiveNeutralHue) ? 6 : 14) : 18) : 12
  }
  private var vibrantNeutralHue: Double {
    DynamicScheme.getRotatedHue(source, [0, 38, 105, 140, 333, 360], [-14, 10, -14, 10, -14])
  }
  private var vibrantNeutralChroma: Double {
    phone ? 28 : (Hct.isBlue(vibrantNeutralHue) ? 28 : 20)
  }

  func neutral() -> TonalPalette {
    if spec == .v2025 {
      switch variant {
      case .neutral: return hc(source.hue, phone ? 1.4 : 6)
      case .tonalSpot: return hc(source.hue, phone ? 5 : 10)
      case .expressive: return hc(expressiveNeutralHue, expressiveNeutralChroma)
      case .vibrant: return hc(vibrantNeutralHue, vibrantNeutralChroma)
      default: break
      }
    }
    switch variant {
    case .content, .fidelity: return hc(source.hue, source.chroma / 8.0)
    case .fruitSalad: return hc(source.hue, 10.0)
    case .monochrome: return hc(source.hue, 0.0)
    case .neutral: return hc(source.hue, 2.0)
    case .rainbow: return hc(source.hue, 0.0)
    case .tonalSpot: return hc(source.hue, 6.0)
    case .expressive: return hc(MathUtils.sanitizeDegreesDouble(source.hue + 15), 8)
    case .vibrant: return hc(source.hue, 10)
    }
  }

  func neutralVariant() -> TonalPalette {
    if spec == .v2025 {
      switch variant {
      case .neutral: return hc(source.hue, (phone ? 1.4 : 6) * 2.2)
      case .tonalSpot: return hc(source.hue, (phone ? 5 : 10) * 1.7)
      case .expressive:
        let h = expressiveNeutralHue
        return hc(h, expressiveNeutralChroma * (h >= 105 && h < 125 ? 1.6 : 2.3))
      case .vibrant: return hc(vibrantNeutralHue, vibrantNeutralChroma * 1.29)
      default: break
      }
    }
    switch variant {
    case .content, .fidelity: return hc(source.hue, (source.chroma / 8.0) + 4.0)
    case .fruitSalad: return hc(source.hue, 16.0)
    case .monochrome: return hc(source.hue, 0.0)
    case .neutral: return hc(source.hue, 2.0)
    case .rainbow: return hc(source.hue, 0.0)
    case .tonalSpot: return hc(source.hue, 8.0)
    case .expressive: return hc(MathUtils.sanitizeDegreesDouble(source.hue + 15), 12)
    case .vibrant: return hc(source.hue, 12)
    }
  }

  func error() -> TonalPalette? {
    guard spec == .v2025 else { return nil }
    let errorHue = DynamicScheme.getPiecewiseHue(source, [0, 3, 13, 23, 33, 43, 153, 273, 360], [12, 22, 32, 12, 22, 32, 22, 12])
    switch variant {
    case .neutral: return hc(errorHue, phone ? 50 : 40)
    case .tonalSpot: return hc(errorHue, phone ? 60 : 48)
    case .expressive: return hc(errorHue, phone ? 64 : 48)
    case .vibrant: return hc(errorHue, phone ? 80 : 60)
    default: return nil
    }
  }
}
