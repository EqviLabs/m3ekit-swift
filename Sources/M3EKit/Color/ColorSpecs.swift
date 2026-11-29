// Swift port of Material Color Utilities color_spec_2021 / color_spec_2025 (0.4.0).
// The 2025 spec overrides each role with `extendSpecVersion`, so a role resolves per the
// scheme's spec version; like the JS, closures call `self`, so overrides apply everywhere.
// Licensed under the Apache License, Version 2.0 (Copyright 2021–2025 Google LLC).
import Foundation

private func cc(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> ContrastCurve { ContrastCurve(a, b, c, d) }
private func isFidelity(_ s: DynamicScheme) -> Bool { s.variant == .fidelity || s.variant == .content }
private func isMonochrome(_ s: DynamicScheme) -> Bool { s.variant == .monochrome }

private func findDesiredChromaByTone(_ hue: Double, _ chroma: Double, _ tone: Double, _ byDecreasingTone: Bool) -> Double {
  var answer = tone
  var closest = Hct.from(hue, chroma, tone)
  if closest.chroma < chroma {
    var peak = closest.chroma
    while closest.chroma < chroma {
      answer += byDecreasingTone ? -1.0 : 1.0
      let candidate = Hct.from(hue, chroma, answer)
      if peak > candidate.chroma { break }
      if abs(candidate.chroma - chroma) < 0.4 { break }
      if abs(candidate.chroma - chroma) < abs(closest.chroma - chroma) { closest = candidate }
      peak = max(peak, candidate.chroma)
    }
  }
  return answer
}

class ColorSpec2021 {
  func highestSurface(_ s: DynamicScheme) -> DynamicColor { s.isDark ? surfaceBright() : surfaceDim() }

  func background() -> DynamicColor {
    .fromPalette(name: "background", palette: { $0.neutralPalette }, tone: { $0.isDark ? 6 : 98 }, isBackground: true)
  }
  func onBackground() -> DynamicColor {
    .fromPalette(name: "on_background", palette: { $0.neutralPalette }, tone: { $0.isDark ? 90 : 10 },
                 background: { _ in self.background() }, contrastCurve: { _ in cc(3, 3, 4.5, 7) })
  }
  func surface() -> DynamicColor {
    .fromPalette(name: "surface", palette: { $0.neutralPalette }, tone: { $0.isDark ? 6 : 98 }, isBackground: true)
  }
  func surfaceDim() -> DynamicColor {
    .fromPalette(name: "surface_dim", palette: { $0.neutralPalette },
                 tone: { $0.isDark ? 6 : cc(87, 87, 80, 75).get($0.contrastLevel) }, isBackground: true)
  }
  func surfaceBright() -> DynamicColor {
    .fromPalette(name: "surface_bright", palette: { $0.neutralPalette },
                 tone: { $0.isDark ? cc(24, 24, 29, 34).get($0.contrastLevel) : 98 }, isBackground: true)
  }
  func surfaceContainerLowest() -> DynamicColor {
    .fromPalette(name: "surface_container_lowest", palette: { $0.neutralPalette },
                 tone: { $0.isDark ? cc(4, 4, 2, 0).get($0.contrastLevel) : 100 }, isBackground: true)
  }
  func surfaceContainerLow() -> DynamicColor {
    .fromPalette(name: "surface_container_low", palette: { $0.neutralPalette },
                 tone: { $0.isDark ? cc(10, 10, 11, 12).get($0.contrastLevel) : cc(96, 96, 96, 95).get($0.contrastLevel) },
                 isBackground: true)
  }
  func surfaceContainer() -> DynamicColor {
    .fromPalette(name: "surface_container", palette: { $0.neutralPalette },
                 tone: { $0.isDark ? cc(12, 12, 16, 20).get($0.contrastLevel) : cc(94, 94, 92, 90).get($0.contrastLevel) },
                 isBackground: true)
  }
  func surfaceContainerHigh() -> DynamicColor {
    .fromPalette(name: "surface_container_high", palette: { $0.neutralPalette },
                 tone: { $0.isDark ? cc(17, 17, 21, 25).get($0.contrastLevel) : cc(92, 92, 88, 85).get($0.contrastLevel) },
                 isBackground: true)
  }
  func surfaceContainerHighest() -> DynamicColor {
    .fromPalette(name: "surface_container_highest", palette: { $0.neutralPalette },
                 tone: { $0.isDark ? cc(22, 22, 26, 30).get($0.contrastLevel) : cc(90, 90, 84, 80).get($0.contrastLevel) },
                 isBackground: true)
  }
  func onSurface() -> DynamicColor {
    .fromPalette(name: "on_surface", palette: { $0.neutralPalette }, tone: { $0.isDark ? 90 : 10 },
                 background: { self.highestSurface($0) }, contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func surfaceVariant() -> DynamicColor {
    .fromPalette(name: "surface_variant", palette: { $0.neutralVariantPalette }, tone: { $0.isDark ? 30 : 90 }, isBackground: true)
  }
  func onSurfaceVariant() -> DynamicColor {
    .fromPalette(name: "on_surface_variant", palette: { $0.neutralVariantPalette }, tone: { $0.isDark ? 80 : 30 },
                 background: { self.highestSurface($0) }, contrastCurve: { _ in cc(3, 4.5, 7, 11) })
  }
  func inverseSurface() -> DynamicColor {
    .fromPalette(name: "inverse_surface", palette: { $0.neutralPalette }, tone: { $0.isDark ? 90 : 20 }, isBackground: true)
  }
  func inverseOnSurface() -> DynamicColor {
    .fromPalette(name: "inverse_on_surface", palette: { $0.neutralPalette }, tone: { $0.isDark ? 20 : 95 },
                 background: { _ in self.inverseSurface() }, contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func outline() -> DynamicColor {
    .fromPalette(name: "outline", palette: { $0.neutralVariantPalette }, tone: { $0.isDark ? 60 : 50 },
                 background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1.5, 3, 4.5, 7) })
  }
  func outlineVariant() -> DynamicColor {
    .fromPalette(name: "outline_variant", palette: { $0.neutralVariantPalette }, tone: { $0.isDark ? 30 : 80 },
                 background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) })
  }
  func shadow() -> DynamicColor { .fromPalette(name: "shadow", palette: { $0.neutralPalette }, tone: { _ in 0 }) }
  func scrim() -> DynamicColor { .fromPalette(name: "scrim", palette: { $0.neutralPalette }, tone: { _ in 0 }) }
  func surfaceTint() -> DynamicColor {
    .fromPalette(name: "surface_tint", palette: { $0.primaryPalette }, tone: { $0.isDark ? 80 : 40 }, isBackground: true)
  }

  func primary() -> DynamicColor {
    .fromPalette(name: "primary", palette: { $0.primaryPalette },
                 tone: { s in isMonochrome(s) ? (s.isDark ? 100 : 0) : (s.isDark ? 80 : 40) },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(3, 4.5, 7, 7) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.primaryContainer(), self.primary(), 10, .nearer, false) })
  }
  func primaryDim() -> DynamicColor? { nil }
  func onPrimary() -> DynamicColor {
    .fromPalette(name: "on_primary", palette: { $0.primaryPalette },
                 tone: { s in isMonochrome(s) ? (s.isDark ? 10 : 90) : (s.isDark ? 20 : 100) },
                 background: { _ in self.primary() }, contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func primaryContainer() -> DynamicColor {
    .fromPalette(name: "primary_container", palette: { $0.primaryPalette },
                 tone: { s in
                   if isFidelity(s) { return s.sourceColorHct.tone }
                   if isMonochrome(s) { return s.isDark ? 85 : 25 }
                   return s.isDark ? 30 : 90
                 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.primaryContainer(), self.primary(), 10, .nearer, false) })
  }
  func onPrimaryContainer() -> DynamicColor {
    .fromPalette(name: "on_primary_container", palette: { $0.primaryPalette },
                 tone: { s in
                   if isFidelity(s) { return DynamicColor.foregroundTone(self.primaryContainer().tone(s), 4.5) }
                   if isMonochrome(s) { return s.isDark ? 0 : 100 }
                   return s.isDark ? 90 : 30
                 },
                 background: { _ in self.primaryContainer() }, contrastCurve: { _ in cc(3, 4.5, 7, 11) })
  }
  func inversePrimary() -> DynamicColor {
    .fromPalette(name: "inverse_primary", palette: { $0.primaryPalette }, tone: { $0.isDark ? 40 : 80 },
                 background: { _ in self.inverseSurface() }, contrastCurve: { _ in cc(3, 4.5, 7, 7) })
  }

  func secondary() -> DynamicColor {
    .fromPalette(name: "secondary", palette: { $0.secondaryPalette }, tone: { $0.isDark ? 80 : 40 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(3, 4.5, 7, 7) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.secondaryContainer(), self.secondary(), 10, .nearer, false) })
  }
  func secondaryDim() -> DynamicColor? { nil }
  func onSecondary() -> DynamicColor {
    .fromPalette(name: "on_secondary", palette: { $0.secondaryPalette },
                 tone: { s in isMonochrome(s) ? (s.isDark ? 10 : 100) : (s.isDark ? 20 : 100) },
                 background: { _ in self.secondary() }, contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func secondaryContainer() -> DynamicColor {
    .fromPalette(name: "secondary_container", palette: { $0.secondaryPalette },
                 tone: { s in
                   let initial: Double = s.isDark ? 30 : 90
                   if isMonochrome(s) { return s.isDark ? 30 : 85 }
                   if !isFidelity(s) { return initial }
                   return findDesiredChromaByTone(s.secondaryPalette.hue, s.secondaryPalette.chroma, initial, !s.isDark)
                 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.secondaryContainer(), self.secondary(), 10, .nearer, false) })
  }
  func onSecondaryContainer() -> DynamicColor {
    .fromPalette(name: "on_secondary_container", palette: { $0.secondaryPalette },
                 tone: { s in
                   if isMonochrome(s) { return s.isDark ? 90 : 10 }
                   if !isFidelity(s) { return s.isDark ? 90 : 30 }
                   return DynamicColor.foregroundTone(self.secondaryContainer().tone(s), 4.5)
                 },
                 background: { _ in self.secondaryContainer() }, contrastCurve: { _ in cc(3, 4.5, 7, 11) })
  }

  func tertiary() -> DynamicColor {
    .fromPalette(name: "tertiary", palette: { $0.tertiaryPalette },
                 tone: { s in isMonochrome(s) ? (s.isDark ? 90 : 25) : (s.isDark ? 80 : 40) },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(3, 4.5, 7, 7) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.tertiaryContainer(), self.tertiary(), 10, .nearer, false) })
  }
  func tertiaryDim() -> DynamicColor? { nil }
  func onTertiary() -> DynamicColor {
    .fromPalette(name: "on_tertiary", palette: { $0.tertiaryPalette },
                 tone: { s in isMonochrome(s) ? (s.isDark ? 10 : 90) : (s.isDark ? 20 : 100) },
                 background: { _ in self.tertiary() }, contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func tertiaryContainer() -> DynamicColor {
    .fromPalette(name: "tertiary_container", palette: { $0.tertiaryPalette },
                 tone: { s in
                   if isMonochrome(s) { return s.isDark ? 60 : 49 }
                   if !isFidelity(s) { return s.isDark ? 30 : 90 }
                   return DislikeAnalyzer.fixIfDisliked(s.tertiaryPalette.getHct(s.sourceColorHct.tone)).tone
                 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.tertiaryContainer(), self.tertiary(), 10, .nearer, false) })
  }
  func onTertiaryContainer() -> DynamicColor {
    .fromPalette(name: "on_tertiary_container", palette: { $0.tertiaryPalette },
                 tone: { s in
                   if isMonochrome(s) { return s.isDark ? 0 : 100 }
                   if !isFidelity(s) { return s.isDark ? 90 : 30 }
                   return DynamicColor.foregroundTone(self.tertiaryContainer().tone(s), 4.5)
                 },
                 background: { _ in self.tertiaryContainer() }, contrastCurve: { _ in cc(3, 4.5, 7, 11) })
  }

  func error() -> DynamicColor {
    .fromPalette(name: "error", palette: { $0.errorPalette }, tone: { $0.isDark ? 80 : 40 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(3, 4.5, 7, 7) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.errorContainer(), self.error(), 10, .nearer, false) })
  }
  func errorDim() -> DynamicColor? { nil }
  func onError() -> DynamicColor {
    .fromPalette(name: "on_error", palette: { $0.errorPalette }, tone: { $0.isDark ? 20 : 100 },
                 background: { _ in self.error() }, contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func errorContainer() -> DynamicColor {
    .fromPalette(name: "error_container", palette: { $0.errorPalette }, tone: { $0.isDark ? 30 : 90 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.errorContainer(), self.error(), 10, .nearer, false) })
  }
  func onErrorContainer() -> DynamicColor {
    .fromPalette(name: "on_error_container", palette: { $0.errorPalette },
                 tone: { s in isMonochrome(s) ? (s.isDark ? 90 : 10) : (s.isDark ? 90 : 30) },
                 background: { _ in self.errorContainer() }, contrastCurve: { _ in cc(3, 4.5, 7, 11) })
  }

  func primaryFixed() -> DynamicColor {
    .fromPalette(name: "primary_fixed", palette: { $0.primaryPalette }, tone: { isMonochrome($0) ? 40.0 : 90.0 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.primaryFixed(), self.primaryFixedDim(), 10, .lighter, true) })
  }
  func primaryFixedDim() -> DynamicColor {
    .fromPalette(name: "primary_fixed_dim", palette: { $0.primaryPalette }, tone: { isMonochrome($0) ? 30.0 : 80.0 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.primaryFixed(), self.primaryFixedDim(), 10, .lighter, true) })
  }
  func onPrimaryFixed() -> DynamicColor {
    .fromPalette(name: "on_primary_fixed", palette: { $0.primaryPalette }, tone: { isMonochrome($0) ? 100.0 : 10.0 },
                 background: { _ in self.primaryFixedDim() }, secondBackground: { _ in self.primaryFixed() },
                 contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func onPrimaryFixedVariant() -> DynamicColor {
    .fromPalette(name: "on_primary_fixed_variant", palette: { $0.primaryPalette }, tone: { isMonochrome($0) ? 90.0 : 30.0 },
                 background: { _ in self.primaryFixedDim() }, secondBackground: { _ in self.primaryFixed() },
                 contrastCurve: { _ in cc(3, 4.5, 7, 11) })
  }
  func secondaryFixed() -> DynamicColor {
    .fromPalette(name: "secondary_fixed", palette: { $0.secondaryPalette }, tone: { isMonochrome($0) ? 80.0 : 90.0 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.secondaryFixed(), self.secondaryFixedDim(), 10, .lighter, true) })
  }
  func secondaryFixedDim() -> DynamicColor {
    .fromPalette(name: "secondary_fixed_dim", palette: { $0.secondaryPalette }, tone: { isMonochrome($0) ? 70.0 : 80.0 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.secondaryFixed(), self.secondaryFixedDim(), 10, .lighter, true) })
  }
  func onSecondaryFixed() -> DynamicColor {
    .fromPalette(name: "on_secondary_fixed", palette: { $0.secondaryPalette }, tone: { _ in 10.0 },
                 background: { _ in self.secondaryFixedDim() }, secondBackground: { _ in self.secondaryFixed() },
                 contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func onSecondaryFixedVariant() -> DynamicColor {
    .fromPalette(name: "on_secondary_fixed_variant", palette: { $0.secondaryPalette }, tone: { isMonochrome($0) ? 25.0 : 30.0 },
                 background: { _ in self.secondaryFixedDim() }, secondBackground: { _ in self.secondaryFixed() },
                 contrastCurve: { _ in cc(3, 4.5, 7, 11) })
  }
  func tertiaryFixed() -> DynamicColor {
    .fromPalette(name: "tertiary_fixed", palette: { $0.tertiaryPalette }, tone: { isMonochrome($0) ? 40.0 : 90.0 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.tertiaryFixed(), self.tertiaryFixedDim(), 10, .lighter, true) })
  }
  func tertiaryFixedDim() -> DynamicColor {
    .fromPalette(name: "tertiary_fixed_dim", palette: { $0.tertiaryPalette }, tone: { isMonochrome($0) ? 30.0 : 80.0 },
                 isBackground: true, background: { self.highestSurface($0) }, contrastCurve: { _ in cc(1, 1, 3, 4.5) },
                 toneDeltaPair: { _ in ToneDeltaPair(self.tertiaryFixed(), self.tertiaryFixedDim(), 10, .lighter, true) })
  }
  func onTertiaryFixed() -> DynamicColor {
    .fromPalette(name: "on_tertiary_fixed", palette: { $0.tertiaryPalette }, tone: { isMonochrome($0) ? 100.0 : 10.0 },
                 background: { _ in self.tertiaryFixedDim() }, secondBackground: { _ in self.tertiaryFixed() },
                 contrastCurve: { _ in cc(4.5, 7, 11, 21) })
  }
  func onTertiaryFixedVariant() -> DynamicColor {
    .fromPalette(name: "on_tertiary_fixed_variant", palette: { $0.tertiaryPalette }, tone: { isMonochrome($0) ? 90.0 : 30.0 },
                 background: { _ in self.tertiaryFixedDim() }, secondBackground: { _ in self.tertiaryFixed() },
                 contrastCurve: { _ in cc(3, 4.5, 7, 11) })
  }
}

// MARK: - 2025

private func tMaxC(_ p: TonalPalette, _ lo: Double = 0, _ hi: Double = 100, _ chromaMultiplier: Double = 1) -> Double {
  MathUtils.clampDouble(lo, hi, findBestToneForChroma(p.hue, p.chroma * chromaMultiplier, 100, true))
}
private func tMinC(_ p: TonalPalette, _ lo: Double = 0, _ hi: Double = 100) -> Double {
  MathUtils.clampDouble(lo, hi, findBestToneForChroma(p.hue, p.chroma, 0, false))
}
private func findBestToneForChroma(_ hue: Double, _ chroma: Double, _ start: Double, _ byDecreasingTone: Bool) -> Double {
  var tone = start
  var answer = tone
  var best = Hct.from(hue, chroma, answer)
  while best.chroma < chroma {
    if tone < 0 || tone > 100 { break }
    tone += byDecreasingTone ? -1.0 : 1.0
    let candidate = Hct.from(hue, chroma, tone)
    if best.chroma < candidate.chroma {
      best = candidate
      answer = tone
    }
  }
  return answer
}
private func getCurve(_ c: Double) -> ContrastCurve {
  switch c {
  case 1.5: return cc(1.5, 1.5, 3, 5.5)
  case 3: return cc(3, 3, 4.5, 7)
  case 4.5: return cc(4.5, 4.5, 7, 11)
  case 6: return cc(6, 6, 7, 11)
  case 7: return cc(7, 7, 11, 21)
  case 9: return cc(9, 9, 11, 21)
  case 11: return cc(11, 11, 21, 21)
  case 21: return cc(21, 21, 21, 21)
  default: return cc(c, c, 7, 21)
  }
}

final class ColorSpec2025: ColorSpec2021 {
  private func phoneBg(_ s: DynamicScheme) -> DynamicColor { s.platform == .phone ? highestSurface(s) : surfaceContainerHigh() }
  private func isYellowNeutral(_ s: DynamicScheme) -> Bool { Hct.isYellow(s.neutralPalette.hue) }

  /// Chroma multiplier shared by on-surface, on-surface-variant, outline and outline-variant.
  private func onSurfaceChroma(_ s: DynamicScheme) -> Double {
    guard s.platform == .phone else { return 1 }
    switch s.variant {
    case .neutral: return 2.2
    case .tonalSpot: return 1.7
    case .expressive: return isYellowNeutral(s) ? (s.isDark ? 3.0 : 2.3) : 1.6
    default: return 1
    }
  }

  override func surface() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "surface", palette: { $0.neutralPalette }, tone: { s in
      guard s.platform == .phone else { return 0 }
      if s.isDark { return 4 }
      if Hct.isYellow(s.neutralPalette.hue) { return 99 }
      return s.variant == .vibrant ? 97 : 98
    }, isBackground: true)
    return extendSpecVersion(super.surface(), .v2025, c)
  }

  override func surfaceDim() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "surface_dim", palette: { $0.neutralPalette }, tone: { s in
      if s.isDark { return 4 }
      if Hct.isYellow(s.neutralPalette.hue) { return 90 }
      return s.variant == .vibrant ? 85 : 87
    }, isBackground: true, chromaMultiplier: { s in
      if !s.isDark {
        switch s.variant {
        case .neutral: return 2.5
        case .tonalSpot: return 1.7
        case .expressive: return Hct.isYellow(s.neutralPalette.hue) ? 2.7 : 1.75
        case .vibrant: return 1.36
        default: break
        }
      }
      return 1
    })
    return extendSpecVersion(super.surfaceDim(), .v2025, c)
  }

  override func surfaceBright() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "surface_bright", palette: { $0.neutralPalette }, tone: { s in
      if s.isDark { return 18 }
      if Hct.isYellow(s.neutralPalette.hue) { return 99 }
      return s.variant == .vibrant ? 97 : 98
    }, isBackground: true, chromaMultiplier: { s in
      if s.isDark {
        switch s.variant {
        case .neutral: return 2.5
        case .tonalSpot: return 1.7
        case .expressive: return Hct.isYellow(s.neutralPalette.hue) ? 2.7 : 1.75
        case .vibrant: return 1.36
        default: break
        }
      }
      return 1
    })
    return extendSpecVersion(super.surfaceBright(), .v2025, c)
  }

  override func surfaceContainerLowest() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "surface_container_lowest", palette: { $0.neutralPalette },
                                     tone: { $0.isDark ? 0 : 100 }, isBackground: true)
    return extendSpecVersion(super.surfaceContainerLowest(), .v2025, c)
  }

  private func container(_ name: String, darkTone: Double, yellow: Double, vibrant: Double, normal: Double, watch: Double,
                         neutral: Double, tonal: Double, exprYellow: Double, expr: Double, vib: Double) -> DynamicColor {
    DynamicColor.fromPalette(name: name, palette: { $0.neutralPalette }, tone: { s in
      guard s.platform == .phone else { return watch }
      if s.isDark { return darkTone }
      if Hct.isYellow(s.neutralPalette.hue) { return yellow }
      return s.variant == .vibrant ? vibrant : normal
    }, isBackground: true, chromaMultiplier: { s in
      guard s.platform == .phone else { return 1 }
      switch s.variant {
      case .neutral: return neutral
      case .tonalSpot: return tonal
      case .expressive: return Hct.isYellow(s.neutralPalette.hue) ? exprYellow : expr
      case .vibrant: return vib
      default: return 1
      }
    })
  }

  override func surfaceContainerLow() -> DynamicColor {
    extendSpecVersion(super.surfaceContainerLow(), .v2025,
                      container("surface_container_low", darkTone: 6, yellow: 98, vibrant: 95, normal: 96, watch: 15,
                                neutral: 1.3, tonal: 1.25, exprYellow: 1.3, expr: 1.15, vib: 1.08))
  }
  override func surfaceContainer() -> DynamicColor {
    extendSpecVersion(super.surfaceContainer(), .v2025,
                      container("surface_container", darkTone: 9, yellow: 96, vibrant: 92, normal: 94, watch: 20,
                                neutral: 1.6, tonal: 1.4, exprYellow: 1.6, expr: 1.3, vib: 1.15))
  }
  override func surfaceContainerHigh() -> DynamicColor {
    extendSpecVersion(super.surfaceContainerHigh(), .v2025,
                      container("surface_container_high", darkTone: 12, yellow: 94, vibrant: 90, normal: 92, watch: 25,
                                neutral: 1.9, tonal: 1.5, exprYellow: 1.95, expr: 1.45, vib: 1.22))
  }

  override func surfaceContainerHighest() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "surface_container_highest", palette: { $0.neutralPalette }, tone: { s in
      if s.isDark { return 15 }
      if Hct.isYellow(s.neutralPalette.hue) { return 92 }
      return s.variant == .vibrant ? 88 : 90
    }, isBackground: true, chromaMultiplier: { s in
      switch s.variant {
      case .neutral: return 2.2
      case .tonalSpot: return 1.7
      case .expressive: return Hct.isYellow(s.neutralPalette.hue) ? 2.3 : 1.6
      case .vibrant: return 1.29
      default: return 1
      }
    })
    return extendSpecVersion(super.surfaceContainerHighest(), .v2025, c)
  }

  override func onSurface() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_surface", palette: { $0.neutralPalette }, tone: { s in
      if s.variant == .vibrant { return tMaxC(s.neutralPalette, 0, 100, 1.1) }
      return DynamicColor.initialToneFromBackground({ self.phoneBg($0) })(s)
    }, chromaMultiplier: { self.onSurfaceChroma($0) }, background: { self.phoneBg($0) },
       contrastCurve: { s in s.isDark && s.platform == .phone ? getCurve(11) : getCurve(9) })
    return extendSpecVersion(super.onSurface(), .v2025, c)
  }

  override func onSurfaceVariant() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_surface_variant", palette: { $0.neutralPalette },
                                     chromaMultiplier: { self.onSurfaceChroma($0) }, background: { self.phoneBg($0) },
                                     contrastCurve: { s in s.platform == .phone ? (s.isDark ? getCurve(6) : getCurve(4.5)) : getCurve(7) })
    return extendSpecVersion(super.onSurfaceVariant(), .v2025, c)
  }

  override func outline() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "outline", palette: { $0.neutralPalette },
                                     chromaMultiplier: { self.onSurfaceChroma($0) }, background: { self.phoneBg($0) },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(3) : getCurve(4.5) })
    return extendSpecVersion(super.outline(), .v2025, c)
  }

  override func outlineVariant() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "outline_variant", palette: { $0.neutralPalette },
                                     chromaMultiplier: { self.onSurfaceChroma($0) }, background: { self.phoneBg($0) },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(1.5) : getCurve(3) })
    return extendSpecVersion(super.outlineVariant(), .v2025, c)
  }

  override func inverseSurface() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "inverse_surface", palette: { $0.neutralPalette },
                                     tone: { $0.isDark ? 98 : 4 }, isBackground: true)
    return extendSpecVersion(super.inverseSurface(), .v2025, c)
  }

  override func inverseOnSurface() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "inverse_on_surface", palette: { $0.neutralPalette },
                                     background: { _ in self.inverseSurface() }, contrastCurve: { _ in getCurve(7) })
    return extendSpecVersion(super.inverseOnSurface(), .v2025, c)
  }

  // MARK: Primary

  override func primary() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "primary", palette: { $0.primaryPalette }, tone: { s in
      switch s.variant {
      case .neutral:
        return s.platform == .phone ? (s.isDark ? 80 : 40) : 90
      case .tonalSpot:
        if s.platform == .phone { return s.isDark ? 80 : tMaxC(s.primaryPalette) }
        return tMaxC(s.primaryPalette, 0, 90)
      case .expressive:
        if s.platform == .phone {
          let h = s.primaryPalette.hue
          return tMaxC(s.primaryPalette, 0, Hct.isYellow(h) ? 25 : (Hct.isCyan(h) ? 88 : 98))
        }
        return tMaxC(s.primaryPalette)
      default:
        if s.platform == .phone { return tMaxC(s.primaryPalette, 0, Hct.isCyan(s.primaryPalette.hue) ? 88 : 98) }
        return tMaxC(s.primaryPalette)
      }
    }, isBackground: true, background: { self.phoneBg($0) },
       contrastCurve: { s in s.platform == .phone ? getCurve(4.5) : getCurve(7) },
       toneDeltaPair: { s in s.platform == .phone
         ? ToneDeltaPair(self.primaryContainer(), self.primary(), 5, .relativeLighter, true, .farther) : nil })
    return extendSpecVersion(super.primary(), .v2025, c)
  }

  override func primaryDim() -> DynamicColor? {
    DynamicColor.fromPalette(name: "primary_dim", palette: { $0.primaryPalette }, tone: { s in
      switch s.variant {
      case .neutral: return 85
      case .tonalSpot: return tMaxC(s.primaryPalette, 0, 90)
      default: return tMaxC(s.primaryPalette)
      }
    }, isBackground: true, background: { _ in self.surfaceContainerHigh() }, contrastCurve: { _ in getCurve(4.5) },
       toneDeltaPair: { _ in ToneDeltaPair(self.primaryDim()!, self.primary(), 5, .darker, true, .farther) })
  }

  override func onPrimary() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_primary", palette: { $0.primaryPalette },
                                     background: { s in s.platform == .phone ? self.primary() : self.primaryDim() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(6) : getCurve(7) })
    return extendSpecVersion(super.onPrimary(), .v2025, c)
  }

  override func primaryContainer() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "primary_container", palette: { $0.primaryPalette }, tone: { s in
      if s.platform == .watch { return 30 }
      let p = s.primaryPalette
      switch s.variant {
      case .neutral: return s.isDark ? 30 : 90
      case .tonalSpot: return s.isDark ? tMinC(p, 35, 93) : tMaxC(p, 0, 90)
      case .expressive: return s.isDark ? tMaxC(p, 30, 93) : tMaxC(p, 78, Hct.isCyan(p.hue) ? 88 : 90)
      default: return s.isDark ? tMinC(p, 66, 93) : tMaxC(p, 66, Hct.isCyan(p.hue) ? 88 : 93)
      }
    }, isBackground: true, background: { s in s.platform == .phone ? self.highestSurface(s) : nil },
       contrastCurve: { s in s.platform == .phone && s.contrastLevel > 0 ? getCurve(1.5) : nil },
       toneDeltaPair: { s in s.platform == .phone
         ? nil : ToneDeltaPair(self.primaryContainer(), self.primaryDim()!, 10, .darker, true, .farther) })
    return extendSpecVersion(super.primaryContainer(), .v2025, c)
  }

  override func onPrimaryContainer() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_primary_container", palette: { $0.primaryPalette },
                                     background: { _ in self.primaryContainer() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(6) : getCurve(7) })
    return extendSpecVersion(super.onPrimaryContainer(), .v2025, c)
  }

  override func primaryFixed() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "primary_fixed", palette: { $0.primaryPalette }, tone: { s in
      self.primaryContainer().getTone(s.copy(isDark: false, contrastLevel: 0))
    }, isBackground: true, background: { s in s.platform == .phone ? self.highestSurface(s) : nil },
       contrastCurve: { s in s.platform == .phone && s.contrastLevel > 0 ? getCurve(1.5) : nil })
    return extendSpecVersion(super.primaryFixed(), .v2025, c)
  }

  override func primaryFixedDim() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "primary_fixed_dim", palette: { $0.primaryPalette },
                                     tone: { self.primaryFixed().getTone($0) }, isBackground: true,
                                     toneDeltaPair: { _ in ToneDeltaPair(self.primaryFixedDim(), self.primaryFixed(), 5, .darker, true, .exact) })
    return extendSpecVersion(super.primaryFixedDim(), .v2025, c)
  }

  override func onPrimaryFixed() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_primary_fixed", palette: { $0.primaryPalette },
                                     background: { _ in self.primaryFixedDim() }, contrastCurve: { _ in getCurve(7) })
    return extendSpecVersion(super.onPrimaryFixed(), .v2025, c)
  }

  override func onPrimaryFixedVariant() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_primary_fixed_variant", palette: { $0.primaryPalette },
                                     background: { _ in self.primaryFixedDim() }, contrastCurve: { _ in getCurve(4.5) })
    return extendSpecVersion(super.onPrimaryFixedVariant(), .v2025, c)
  }

  override func inversePrimary() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "inverse_primary", palette: { $0.primaryPalette }, tone: { tMaxC($0.primaryPalette) },
                                     background: { _ in self.inverseSurface() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(6) : getCurve(7) })
    return extendSpecVersion(super.inversePrimary(), .v2025, c)
  }

  // MARK: Secondary

  override func secondary() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "secondary", palette: { $0.secondaryPalette }, tone: { s in
      let p = s.secondaryPalette
      if s.platform == .watch { return s.variant == .neutral ? 90 : tMaxC(p, 0, 90) }
      switch s.variant {
      case .neutral: return s.isDark ? tMinC(p, 0, 98) : tMaxC(p)
      case .vibrant: return tMaxC(p, 0, s.isDark ? 90 : 98)
      default: return s.isDark ? 80 : tMaxC(p)
      }
    }, isBackground: true, background: { self.phoneBg($0) },
       contrastCurve: { s in s.platform == .phone ? getCurve(4.5) : getCurve(7) },
       toneDeltaPair: { s in s.platform == .phone
         ? ToneDeltaPair(self.secondaryContainer(), self.secondary(), 5, .relativeLighter, true, .farther) : nil })
    return extendSpecVersion(super.secondary(), .v2025, c)
  }

  override func secondaryDim() -> DynamicColor? {
    DynamicColor.fromPalette(name: "secondary_dim", palette: { $0.secondaryPalette }, tone: { s in
      s.variant == .neutral ? 85 : tMaxC(s.secondaryPalette, 0, 90)
    }, isBackground: true, background: { _ in self.surfaceContainerHigh() }, contrastCurve: { _ in getCurve(4.5) },
       toneDeltaPair: { _ in ToneDeltaPair(self.secondaryDim()!, self.secondary(), 5, .darker, true, .farther) })
  }

  override func onSecondary() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_secondary", palette: { $0.secondaryPalette },
                                     background: { s in s.platform == .phone ? self.secondary() : self.secondaryDim() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(6) : getCurve(7) })
    return extendSpecVersion(super.onSecondary(), .v2025, c)
  }

  override func secondaryContainer() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "secondary_container", palette: { $0.secondaryPalette }, tone: { s in
      if s.platform == .watch { return 30 }
      let p = s.secondaryPalette
      switch s.variant {
      case .vibrant: return s.isDark ? tMinC(p, 30, 40) : tMaxC(p, 84, 90)
      case .expressive: return s.isDark ? 15 : tMaxC(p, 90, 95)
      default: return s.isDark ? 25 : 90
      }
    }, isBackground: true, background: { s in s.platform == .phone ? self.highestSurface(s) : nil },
       contrastCurve: { s in s.platform == .phone && s.contrastLevel > 0 ? getCurve(1.5) : nil },
       toneDeltaPair: { s in s.platform == .watch
         ? ToneDeltaPair(self.secondaryContainer(), self.secondaryDim()!, 10, .darker, true, .farther) : nil })
    return extendSpecVersion(super.secondaryContainer(), .v2025, c)
  }

  override func onSecondaryContainer() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_secondary_container", palette: { $0.secondaryPalette },
                                     background: { _ in self.secondaryContainer() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(6) : getCurve(7) })
    return extendSpecVersion(super.onSecondaryContainer(), .v2025, c)
  }

  override func secondaryFixed() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "secondary_fixed", palette: { $0.secondaryPalette }, tone: { s in
      self.secondaryContainer().getTone(s.copy(isDark: false, contrastLevel: 0))
    }, isBackground: true, background: { s in s.platform == .phone ? self.highestSurface(s) : nil },
       contrastCurve: { s in s.platform == .phone && s.contrastLevel > 0 ? getCurve(1.5) : nil })
    return extendSpecVersion(super.secondaryFixed(), .v2025, c)
  }

  override func secondaryFixedDim() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "secondary_fixed_dim", palette: { $0.secondaryPalette },
                                     tone: { self.secondaryFixed().getTone($0) }, isBackground: true,
                                     toneDeltaPair: { _ in ToneDeltaPair(self.secondaryFixedDim(), self.secondaryFixed(), 5, .darker, true, .exact) })
    return extendSpecVersion(super.secondaryFixedDim(), .v2025, c)
  }

  override func onSecondaryFixed() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_secondary_fixed", palette: { $0.secondaryPalette },
                                     background: { _ in self.secondaryFixedDim() }, contrastCurve: { _ in getCurve(7) })
    return extendSpecVersion(super.onSecondaryFixed(), .v2025, c)
  }

  override func onSecondaryFixedVariant() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_secondary_fixed_variant", palette: { $0.secondaryPalette },
                                     background: { _ in self.secondaryFixedDim() }, contrastCurve: { _ in getCurve(4.5) })
    return extendSpecVersion(super.onSecondaryFixedVariant(), .v2025, c)
  }

  // MARK: Tertiary

  override func tertiary() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "tertiary", palette: { $0.tertiaryPalette }, tone: { s in
      let p = s.tertiaryPalette
      if s.platform == .watch { return s.variant == .tonalSpot ? tMaxC(p, 0, 90) : tMaxC(p) }
      if s.variant == .expressive || s.variant == .vibrant {
        return tMaxC(p, 0, Hct.isCyan(p.hue) ? 88 : (s.isDark ? 98 : 100))
      }
      return s.isDark ? tMaxC(p, 0, 98) : tMaxC(p)
    }, isBackground: true, background: { self.phoneBg($0) },
       contrastCurve: { s in s.platform == .phone ? getCurve(4.5) : getCurve(7) },
       toneDeltaPair: { s in s.platform == .phone
         ? ToneDeltaPair(self.tertiaryContainer(), self.tertiary(), 5, .relativeLighter, true, .farther) : nil })
    return extendSpecVersion(super.tertiary(), .v2025, c)
  }

  override func tertiaryDim() -> DynamicColor? {
    DynamicColor.fromPalette(name: "tertiary_dim", palette: { $0.tertiaryPalette }, tone: { s in
      s.variant == .tonalSpot ? tMaxC(s.tertiaryPalette, 0, 90) : tMaxC(s.tertiaryPalette)
    }, isBackground: true, background: { _ in self.surfaceContainerHigh() }, contrastCurve: { _ in getCurve(4.5) },
       toneDeltaPair: { _ in ToneDeltaPair(self.tertiaryDim()!, self.tertiary(), 5, .darker, true, .farther) })
  }

  override func onTertiary() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_tertiary", palette: { $0.tertiaryPalette },
                                     background: { s in s.platform == .phone ? self.tertiary() : self.tertiaryDim() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(6) : getCurve(7) })
    return extendSpecVersion(super.onTertiary(), .v2025, c)
  }

  override func tertiaryContainer() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "tertiary_container", palette: { $0.tertiaryPalette }, tone: { s in
      let p = s.tertiaryPalette
      if s.platform == .watch { return s.variant == .tonalSpot ? tMaxC(p, 0, 90) : tMaxC(p) }
      switch s.variant {
      case .neutral: return s.isDark ? tMaxC(p, 0, 93) : tMaxC(p, 0, 96)
      case .tonalSpot: return tMaxC(p, 0, s.isDark ? 93 : 100)
      case .expressive: return tMaxC(p, 75, Hct.isCyan(p.hue) ? 88 : (s.isDark ? 93 : 100))
      default: return s.isDark ? tMaxC(p, 0, 93) : tMaxC(p, 72, 100)
      }
    }, isBackground: true, background: { s in s.platform == .phone ? self.highestSurface(s) : nil },
       contrastCurve: { s in s.platform == .phone && s.contrastLevel > 0 ? getCurve(1.5) : nil },
       toneDeltaPair: { s in s.platform == .watch
         ? ToneDeltaPair(self.tertiaryContainer(), self.tertiaryDim()!, 10, .darker, true, .farther) : nil })
    return extendSpecVersion(super.tertiaryContainer(), .v2025, c)
  }

  override func onTertiaryContainer() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_tertiary_container", palette: { $0.tertiaryPalette },
                                     background: { _ in self.tertiaryContainer() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(6) : getCurve(7) })
    return extendSpecVersion(super.onTertiaryContainer(), .v2025, c)
  }

  override func tertiaryFixed() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "tertiary_fixed", palette: { $0.tertiaryPalette }, tone: { s in
      self.tertiaryContainer().getTone(s.copy(isDark: false, contrastLevel: 0))
    }, isBackground: true, background: { s in s.platform == .phone ? self.highestSurface(s) : nil },
       contrastCurve: { s in s.platform == .phone && s.contrastLevel > 0 ? getCurve(1.5) : nil })
    return extendSpecVersion(super.tertiaryFixed(), .v2025, c)
  }

  override func tertiaryFixedDim() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "tertiary_fixed_dim", palette: { $0.tertiaryPalette },
                                     tone: { self.tertiaryFixed().getTone($0) }, isBackground: true,
                                     toneDeltaPair: { _ in ToneDeltaPair(self.tertiaryFixedDim(), self.tertiaryFixed(), 5, .darker, true, .exact) })
    return extendSpecVersion(super.tertiaryFixedDim(), .v2025, c)
  }

  override func onTertiaryFixed() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_tertiary_fixed", palette: { $0.tertiaryPalette },
                                     background: { _ in self.tertiaryFixedDim() }, contrastCurve: { _ in getCurve(7) })
    return extendSpecVersion(super.onTertiaryFixed(), .v2025, c)
  }

  override func onTertiaryFixedVariant() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_tertiary_fixed_variant", palette: { $0.tertiaryPalette },
                                     background: { _ in self.tertiaryFixedDim() }, contrastCurve: { _ in getCurve(4.5) })
    return extendSpecVersion(super.onTertiaryFixedVariant(), .v2025, c)
  }

  // MARK: Error

  override func error() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "error", palette: { $0.errorPalette }, tone: { s in
      if s.platform == .phone { return s.isDark ? tMinC(s.errorPalette, 0, 98) : tMaxC(s.errorPalette) }
      return tMinC(s.errorPalette)
    }, isBackground: true, background: { self.phoneBg($0) },
       contrastCurve: { s in s.platform == .phone ? getCurve(4.5) : getCurve(7) },
       toneDeltaPair: { s in s.platform == .phone
         ? ToneDeltaPair(self.errorContainer(), self.error(), 5, .relativeLighter, true, .farther) : nil })
    return extendSpecVersion(super.error(), .v2025, c)
  }

  override func errorDim() -> DynamicColor? {
    DynamicColor.fromPalette(name: "error_dim", palette: { $0.errorPalette }, tone: { tMinC($0.errorPalette) },
                             isBackground: true, background: { _ in self.surfaceContainerHigh() }, contrastCurve: { _ in getCurve(4.5) },
                             toneDeltaPair: { _ in ToneDeltaPair(self.errorDim()!, self.error(), 5, .darker, true, .farther) })
  }

  override func onError() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_error", palette: { $0.errorPalette },
                                     background: { s in s.platform == .phone ? self.error() : self.errorDim() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(6) : getCurve(7) })
    return extendSpecVersion(super.onError(), .v2025, c)
  }

  override func errorContainer() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "error_container", palette: { $0.errorPalette }, tone: { s in
      if s.platform == .watch { return 30 }
      return s.isDark ? tMinC(s.errorPalette, 30, 93) : tMaxC(s.errorPalette, 0, 90)
    }, isBackground: true, background: { s in s.platform == .phone ? self.highestSurface(s) : nil },
       contrastCurve: { s in s.platform == .phone && s.contrastLevel > 0 ? getCurve(1.5) : nil },
       toneDeltaPair: { s in s.platform == .watch
         ? ToneDeltaPair(self.errorContainer(), self.errorDim()!, 10, .darker, true, .farther) : nil })
    return extendSpecVersion(super.errorContainer(), .v2025, c)
  }

  override func onErrorContainer() -> DynamicColor {
    let c = DynamicColor.fromPalette(name: "on_error_container", palette: { $0.errorPalette },
                                     background: { _ in self.errorContainer() },
                                     contrastCurve: { s in s.platform == .phone ? getCurve(4.5) : getCurve(7) })
    return extendSpecVersion(super.onErrorContainer(), .v2025, c)
  }

  // MARK: Aliases

  override func surfaceVariant() -> DynamicColor {
    extendSpecVersion(super.surfaceVariant(), .v2025, surfaceContainerHighest().clone(name: "surface_variant"))
  }
  override func surfaceTint() -> DynamicColor {
    extendSpecVersion(super.surfaceTint(), .v2025, primary().clone(name: "surface_tint"))
  }
  override func background() -> DynamicColor {
    extendSpecVersion(super.background(), .v2025, surface().clone(name: "background"))
  }
  override func onBackground() -> DynamicColor {
    let c = onSurface().clone(name: "on_background", tone: { s in s.platform == .watch ? 100.0 : self.onSurface().getTone(s) })
    return extendSpecVersion(super.onBackground(), .v2025, c)
  }
}
