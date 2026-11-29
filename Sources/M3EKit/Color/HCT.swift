// Swift port of Material Color Utilities (utils, hct, palettes, contrast, dislike, temperature).
// Ported from @material/material-color-utilities 0.4.0 so seed schemes match the React Native
// package exactly. Licensed under the Apache License, Version 2.0 (Copyright 2021–2025 Google LLC).
import Foundation

// MARK: - Math

enum MathUtils {
  static func signum(_ n: Double) -> Double { n < 0 ? -1 : (n == 0 ? 0 : 1) }
  static func lerp(_ start: Double, _ stop: Double, _ amount: Double) -> Double { (1.0 - amount) * start + amount * stop }
  static func clampInt(_ lo: Int, _ hi: Int, _ v: Int) -> Int { v < lo ? lo : (v > hi ? hi : v) }
  static func clampDouble(_ lo: Double, _ hi: Double, _ v: Double) -> Double { v < lo ? lo : (v > hi ? hi : v) }
  static func sanitizeDegreesInt(_ d: Int) -> Int { var x = d % 360; if x < 0 { x += 360 }; return x }
  static func sanitizeDegreesDouble(_ d: Double) -> Double {
    var x = d.truncatingRemainder(dividingBy: 360.0)
    if x < 0 { x += 360.0 }
    return x
  }
  static func rotationDirection(_ from: Double, _ to: Double) -> Double {
    sanitizeDegreesDouble(to - from) <= 180.0 ? 1.0 : -1.0
  }
  static func differenceDegrees(_ a: Double, _ b: Double) -> Double { 180.0 - abs(abs(a - b) - 180.0) }
  static func matrixMultiply(_ row: [Double], _ m: [[Double]]) -> [Double] {
    [row[0] * m[0][0] + row[1] * m[0][1] + row[2] * m[0][2],
     row[0] * m[1][0] + row[1] * m[1][1] + row[2] * m[1][2],
     row[0] * m[2][0] + row[1] * m[2][1] + row[2] * m[2][2]]
  }
  /// JavaScript `Math.round` (half up).
  static func jsRound(_ x: Double) -> Double { (x + 0.5).rounded(.down) }
}

// MARK: - Color utils

enum ColorUtils {
  static let srgbToXyz: [[Double]] = [
    [0.41233895, 0.35762064, 0.18051042],
    [0.2126, 0.7152, 0.0722],
    [0.01932141, 0.11916382, 0.95034478],
  ]
  static let xyzToSrgb: [[Double]] = [
    [3.2413774792388685, -1.5376652402851851, -0.49885366846268053],
    [-0.9691452513005321, 1.8758853451067872, 0.04156585616912061],
    [0.05562093689691305, -0.20395524564742123, 1.0571799111220335],
  ]
  static let whitePointD65: [Double] = [95.047, 100.0, 108.883]

  static func argbFromRgb(_ r: Int, _ g: Int, _ b: Int) -> Int {
    (255 << 24) | ((r & 255) << 16) | ((g & 255) << 8) | (b & 255)
  }
  static func argbFromLinrgb(_ l: [Double]) -> Int { argbFromRgb(delinearized(l[0]), delinearized(l[1]), delinearized(l[2])) }
  static func alphaFromArgb(_ argb: Int) -> Int { (argb >> 24) & 255 }
  static func redFromArgb(_ argb: Int) -> Int { (argb >> 16) & 255 }
  static func greenFromArgb(_ argb: Int) -> Int { (argb >> 8) & 255 }
  static func blueFromArgb(_ argb: Int) -> Int { argb & 255 }

  static func argbFromXyz(_ x: Double, _ y: Double, _ z: Double) -> Int {
    let m = xyzToSrgb
    let lr = m[0][0] * x + m[0][1] * y + m[0][2] * z
    let lg = m[1][0] * x + m[1][1] * y + m[1][2] * z
    let lb = m[2][0] * x + m[2][1] * y + m[2][2] * z
    return argbFromRgb(delinearized(lr), delinearized(lg), delinearized(lb))
  }

  static func xyzFromArgb(_ argb: Int) -> [Double] {
    MathUtils.matrixMultiply([linearized(redFromArgb(argb)), linearized(greenFromArgb(argb)), linearized(blueFromArgb(argb))], srgbToXyz)
  }

  static func labFromArgb(_ argb: Int) -> [Double] {
    let xyz = xyzFromArgb(argb)
    let fx = labF(xyz[0] / whitePointD65[0]), fy = labF(xyz[1] / whitePointD65[1]), fz = labF(xyz[2] / whitePointD65[2])
    return [116.0 * fy - 16, 500.0 * (fx - fy), 200.0 * (fy - fz)]
  }

  static func argbFromLstar(_ lstar: Double) -> Int {
    let c = delinearized(yFromLstar(lstar))
    return argbFromRgb(c, c, c)
  }
  static func lstarFromArgb(_ argb: Int) -> Double { 116.0 * labF(xyzFromArgb(argb)[1] / 100.0) - 16.0 }
  static func yFromLstar(_ lstar: Double) -> Double { 100.0 * labInvf((lstar + 16.0) / 116.0) }
  static func lstarFromY(_ y: Double) -> Double { labF(y / 100.0) * 116.0 - 16.0 }

  static func linearized(_ c: Int) -> Double {
    let n = Double(c) / 255.0
    return n <= 0.040449936 ? n / 12.92 * 100.0 : pow((n + 0.055) / 1.055, 2.4) * 100.0
  }
  static func delinearized(_ c: Double) -> Int {
    let n = c / 100.0
    let d = n <= 0.0031308 ? n * 12.92 : 1.055 * pow(n, 1.0 / 2.4) - 0.055
    return MathUtils.clampInt(0, 255, Int(MathUtils.jsRound(d * 255.0)))
  }

  private static func labF(_ t: Double) -> Double {
    let e = 216.0 / 24389.0, kappa = 24389.0 / 27.0
    return t > e ? pow(t, 1.0 / 3.0) : (kappa * t + 16) / 116
  }
  private static func labInvf(_ ft: Double) -> Double {
    let e = 216.0 / 24389.0, kappa = 24389.0 / 27.0
    let ft3 = ft * ft * ft
    return ft3 > e ? ft3 : (116 * ft - 16) / kappa
  }
}

// MARK: - Viewing conditions

struct ViewingConditions {
  let n, aw, nbb, ncb, c, nc: Double
  let rgbD: [Double]
  let fl, fLRoot, z: Double

  static let standard = make()

  static func make(whitePoint: [Double] = ColorUtils.whitePointD65,
                   adaptingLuminance: Double = (200.0 / Double.pi) * ColorUtils.yFromLstar(50.0) / 100.0,
                   backgroundLstar: Double = 50.0, surround: Double = 2.0, discountingIlluminant: Bool = false) -> ViewingConditions {
    let xyz = whitePoint
    let rW = xyz[0] * 0.401288 + xyz[1] * 0.650173 + xyz[2] * -0.051461
    let gW = xyz[0] * -0.250268 + xyz[1] * 1.204414 + xyz[2] * 0.045854
    let bW = xyz[0] * -0.002079 + xyz[1] * 0.048952 + xyz[2] * 0.953127
    let f = 0.8 + surround / 10.0
    let c = f >= 0.9 ? MathUtils.lerp(0.59, 0.69, (f - 0.9) * 10.0) : MathUtils.lerp(0.525, 0.59, (f - 0.8) * 10.0)
    var d = discountingIlluminant ? 1.0 : f * (1.0 - (1.0 / 3.6) * exp((-adaptingLuminance - 42.0) / 92.0))
    d = d > 1.0 ? 1.0 : (d < 0.0 ? 0.0 : d)
    let nc = f
    let rgbD = [d * (100.0 / rW) + 1.0 - d, d * (100.0 / gW) + 1.0 - d, d * (100.0 / bW) + 1.0 - d]
    let k = 1.0 / (5.0 * adaptingLuminance + 1.0)
    let k4 = k * k * k * k
    let k4F = 1.0 - k4
    let fl = k4 * adaptingLuminance + 0.1 * k4F * k4F * cbrt(5.0 * adaptingLuminance)
    let n = ColorUtils.yFromLstar(backgroundLstar) / whitePoint[1]
    let z = 1.48 + n.squareRoot()
    let nbb = 0.725 / pow(n, 0.2)
    let ncb = nbb
    let f0 = pow((fl * rgbD[0] * rW) / 100.0, 0.42)
    let f1 = pow((fl * rgbD[1] * gW) / 100.0, 0.42)
    let f2 = pow((fl * rgbD[2] * bW) / 100.0, 0.42)
    let rgbA = [(400.0 * f0) / (f0 + 27.13), (400.0 * f1) / (f1 + 27.13), (400.0 * f2) / (f2 + 27.13)]
    let aw = (2.0 * rgbA[0] + rgbA[1] + 0.05 * rgbA[2]) * nbb
    return ViewingConditions(n: n, aw: aw, nbb: nbb, ncb: ncb, c: c, nc: nc, rgbD: rgbD, fl: fl, fLRoot: pow(fl, 0.25), z: z)
  }
}

// MARK: - CAM16

struct Cam16 {
  let hue, chroma, j, q, m, s, jstar, astar, bstar: Double

  static func fromInt(_ argb: Int) -> Cam16 { fromIntInViewingConditions(argb, .standard) }

  static func fromIntInViewingConditions(_ argb: Int, _ vc: ViewingConditions) -> Cam16 {
    let redL = ColorUtils.linearized((argb & 0x00ff0000) >> 16)
    let greenL = ColorUtils.linearized((argb & 0x0000ff00) >> 8)
    let blueL = ColorUtils.linearized(argb & 0x000000ff)
    let x = 0.41233895 * redL + 0.35762064 * greenL + 0.18051042 * blueL
    let y = 0.2126 * redL + 0.7152 * greenL + 0.0722 * blueL
    let z = 0.01932141 * redL + 0.11916382 * greenL + 0.95034478 * blueL
    return fromXyzInViewingConditions(x, y, z, vc, sanitizeHue: true)
  }

  static func fromXyzInViewingConditions(_ x: Double, _ y: Double, _ z: Double, _ vc: ViewingConditions,
                                         sanitizeHue: Bool = false) -> Cam16 {
    let rC = 0.401288 * x + 0.650173 * y - 0.051461 * z
    let gC = -0.250268 * x + 1.204414 * y + 0.045854 * z
    let bC = -0.002079 * x + 0.048952 * y + 0.953127 * z
    let rD = vc.rgbD[0] * rC, gD = vc.rgbD[1] * gC, bD = vc.rgbD[2] * bC
    let rAF = pow((vc.fl * abs(rD)) / 100.0, 0.42)
    let gAF = pow((vc.fl * abs(gD)) / 100.0, 0.42)
    let bAF = pow((vc.fl * abs(bD)) / 100.0, 0.42)
    let rA = (MathUtils.signum(rD) * 400.0 * rAF) / (rAF + 27.13)
    let gA = (MathUtils.signum(gD) * 400.0 * gAF) / (gAF + 27.13)
    let bA = (MathUtils.signum(bD) * 400.0 * bAF) / (bAF + 27.13)
    let a = (11.0 * rA + -12.0 * gA + bA) / 11.0
    let b = (rA + gA - 2.0 * bA) / 9.0
    let u = (20.0 * rA + 20.0 * gA + 21.0 * bA) / 20.0
    let p2 = (40.0 * rA + 20.0 * gA + bA) / 20.0
    let atanDegrees = (atan2(b, a) * 180.0) / Double.pi
    let hue: Double = sanitizeHue ? MathUtils.sanitizeDegreesDouble(atanDegrees)
      : (atanDegrees < 0 ? atanDegrees + 360.0 : (atanDegrees >= 360 ? atanDegrees - 360 : atanDegrees))
    let hueRadians = (hue * Double.pi) / 180.0
    let ac = p2 * vc.nbb
    let j = 100.0 * pow(ac / vc.aw, vc.c * vc.z)
    let q = (4.0 / vc.c) * (j / 100.0).squareRoot() * (vc.aw + 4.0) * vc.fLRoot
    let huePrime = hue < 20.14 ? hue + 360 : hue
    let eHue = 0.25 * (cos((huePrime * Double.pi) / 180.0 + 2.0) + 3.8)
    let p1 = (50000.0 / 13.0) * eHue * vc.nc * vc.ncb
    let t = (p1 * (a * a + b * b).squareRoot()) / (u + 0.305)
    let alpha = pow(t, 0.9) * pow(1.64 - pow(0.29, vc.n), 0.73)
    let c = alpha * (j / 100.0).squareRoot()
    let m = c * vc.fLRoot
    let s = 50.0 * ((alpha * vc.c) / (vc.aw + 4.0)).squareRoot()
    let jstar = ((1.0 + 100.0 * 0.007) * j) / (1.0 + 0.007 * j)
    let mstar = (1.0 / 0.0228) * log(1.0 + 0.0228 * m)
    return Cam16(hue: hue, chroma: c, j: j, q: q, m: m, s: s, jstar: jstar,
                 astar: mstar * cos(hueRadians), bstar: mstar * sin(hueRadians))
  }

  static func fromJch(_ j: Double, _ c: Double, _ h: Double) -> Cam16 { fromJchInViewingConditions(j, c, h, .standard) }

  static func fromJchInViewingConditions(_ j: Double, _ c: Double, _ h: Double, _ vc: ViewingConditions) -> Cam16 {
    let q = (4.0 / vc.c) * (j / 100.0).squareRoot() * (vc.aw + 4.0) * vc.fLRoot
    let m = c * vc.fLRoot
    let alpha = c / (j / 100.0).squareRoot()
    let s = 50.0 * ((alpha * vc.c) / (vc.aw + 4.0)).squareRoot()
    let hueRadians = (h * Double.pi) / 180.0
    let jstar = ((1.0 + 100.0 * 0.007) * j) / (1.0 + 0.007 * j)
    let mstar = (1.0 / 0.0228) * log(1.0 + 0.0228 * m)
    return Cam16(hue: h, chroma: c, j: j, q: q, m: m, s: s, jstar: jstar,
                 astar: mstar * cos(hueRadians), bstar: mstar * sin(hueRadians))
  }

  func toInt() -> Int { viewed(.standard) }

  func viewed(_ vc: ViewingConditions) -> Int {
    let xyz = xyzInViewingConditions(vc)
    return ColorUtils.argbFromXyz(xyz[0], xyz[1], xyz[2])
  }

  func xyzInViewingConditions(_ vc: ViewingConditions) -> [Double] {
    let alpha = (chroma == 0.0 || j == 0.0) ? 0.0 : chroma / (j / 100.0).squareRoot()
    let t = pow(alpha / pow(1.64 - pow(0.29, vc.n), 0.73), 1.0 / 0.9)
    let hRad = hue * Double.pi / 180.0
    let eHue = 0.25 * (cos(hRad + 2.0) + 3.8)
    let ac = vc.aw * pow(j / 100.0, 1.0 / vc.c / vc.z)
    let p1 = eHue * (50000.0 / 13.0) * vc.nc * vc.ncb
    let p2 = ac / vc.nbb
    let hSin = sin(hRad), hCos = cos(hRad)
    let gamma = 23.0 * (p2 + 0.305) * t / (23.0 * p1 + 11 * t * hCos + 108.0 * t * hSin)
    let a = gamma * hCos, b = gamma * hSin
    let rA = (460.0 * p2 + 451.0 * a + 288.0 * b) / 1403.0
    let gA = (460.0 * p2 - 891.0 * a - 261.0 * b) / 1403.0
    let bA = (460.0 * p2 - 220.0 * a - 6300.0 * b) / 1403.0
    func channel(_ v: Double) -> Double {
      let base = max(0, (27.13 * abs(v)) / (400.0 - abs(v)))
      return MathUtils.signum(v) * (100.0 / vc.fl) * pow(base, 1.0 / 0.42)
    }
    let rF = channel(rA) / vc.rgbD[0], gF = channel(gA) / vc.rgbD[1], bF = channel(bA) / vc.rgbD[2]
    return [1.86206786 * rF - 1.01125463 * gF + 0.14918677 * bF,
            0.38752654 * rF + 0.62144744 * gF - 0.00897398 * bF,
            -0.01584150 * rF - 0.03412294 * gF + 1.04996444 * bF]
  }
}

// MARK: - HCT solver

enum HctSolver {
  static let scaledDiscountFromLinrgb: [[Double]] = [
    [0.001200833568784504, 0.002389694492170889, 0.0002795742885861124],
    [0.0005891086651375999, 0.0029785502573438758, 0.0003270666104008398],
    [0.00010146692491640572, 0.0005364214359186694, 0.0032979401770712076],
  ]
  static let linrgbFromScaledDiscount: [[Double]] = [
    [1373.2198709594231, -1100.4251190754821, -7.278681089101213],
    [-271.815969077903, 559.6580465940733, -32.46047482791194],
    [1.9622899599665666, -57.173814538844006, 308.7233197812385],
  ]
  static let yFromLinrgb: [Double] = [0.2126, 0.7152, 0.0722]
  static let criticalPlanes: [Double] = [
    0.015176349177441876, 0.045529047532325624, 0.07588174588720938, 0.10623444424209313,
    0.13658714259697685, 0.16693984095186062, 0.19729253930674434, 0.2276452376616281,
    0.2579979360165119, 0.28835063437139563, 0.3188300904430532, 0.350925934958123,
    0.3848314933096426, 0.42057480301049466, 0.458183274052838, 0.4976837250274023,
    0.5391024159806381, 0.5824650784040898, 0.6277969426914107, 0.6751227633498623,
    0.7244668422128921, 0.775853049866786, 0.829304845476233, 0.8848452951698498,
    0.942497089126609, 1.0022825574869039, 1.0642236851973577, 1.1283421258858297,
    1.1946592148522128, 1.2631959812511864, 1.3339731595349034, 1.407011200216447,
    1.4823302800086415, 1.5599503113873272, 1.6398909516233677, 1.7221716113234105,
    1.8068114625156377, 1.8938294463134073, 1.9832442801866852, 2.075074464868551,
    2.1693382909216234, 2.2660538449872063, 2.36523901573795, 2.4669114995532007,
    2.5710888059345764, 2.6777882626779785, 2.7870270208169257, 2.898822059350997,
    3.0131901897720907, 3.1301480604002863, 3.2497121605402226, 3.3718988244681087,
    3.4967242352587946, 3.624204428461639, 3.754355295633311, 3.887192587735158,
    4.022731918402185, 4.160988767090289, 4.301978482107941, 4.445716283538092,
    4.592217266055746, 4.741496401646282, 4.893568542229298, 5.048448422192488,
    5.20615066083972, 5.3666897647573375, 5.5300801301023865, 5.696336044816294,
    5.865471690767354, 6.037501145825082, 6.212438385869475, 6.390297286737924,
    6.571091626112461, 6.7548350853498045, 6.941541251256611, 7.131223617812143,
    7.323895587840543, 7.5195704746346665, 7.7182615035334345, 7.919981813454504,
    8.124744458384042, 8.332562408825165, 8.543448553206703, 8.757415699253682,
    8.974476575321063, 9.194643831691977, 9.417930041841839, 9.644347703669503,
    9.873909240696694, 10.106627003236781, 10.342513269534024, 10.58158024687427,
    10.8238400726681, 11.069304815507364, 11.317986476196008, 11.569896988756009,
    11.825048221409341, 12.083451977536606, 12.345119996613247, 12.610063955123938,
    12.878295467455942, 13.149826086772048, 13.42466730586372, 13.702830557985108,
    13.984327217668513, 14.269168601521828, 14.55736596900856, 14.848930523210871,
    15.143873411576273, 15.44220572664832, 15.743938506781891, 16.04908273684337,
    16.35764934889634, 16.66964922287304, 16.985093187232053, 17.30399201960269,
    17.62635644741625, 17.95219714852476, 18.281524751807332, 18.614349837764564,
    18.95068293910138, 19.290534541298456, 19.633915083172692, 19.98083495742689,
    20.331304511189067, 20.685334046541502, 21.042933821039977, 21.404114048223256,
    21.76888489811322, 22.137256497705877, 22.50923893145328, 22.884842241736916,
    23.264076429332462, 23.6469514538663, 24.033477234264016, 24.42366364919083,
    24.817520537484558, 25.21505769858089, 25.61628489293138, 26.021211842414342,
    26.429848230738664, 26.842203703840827, 27.258287870275353, 27.678110301598522,
    28.10168053274597, 28.529008062403893, 28.96010235337422, 29.39497283293396,
    29.83362889318845, 30.276079891419332, 30.722335150426627, 31.172403958865512,
    31.62629557157785, 32.08401920991837, 32.54558406207592, 33.010999283389665,
    33.4802739966603, 33.953417292456834, 34.430438229418264, 34.911345834551085,
    35.39614910352207, 35.88485700094671, 36.37747846067349, 36.87402238606382,
    37.37449765026789, 37.87891309649659, 38.38727753828926, 38.89959975977785,
    39.41588851594697, 39.93615253289054, 40.460400508064545, 40.98864111053629,
    41.520882981230194, 42.05713473317016, 42.597404951718396, 43.141702194811224,
    43.6900349931913, 44.24241185063697, 44.798841244188324, 45.35933162437017,
    45.92389141541209, 46.49252901546552, 47.065252796817916, 47.64207110610409,
    48.22299226451468, 48.808024568002054, 49.3971762874833, 49.9904556690408,
    50.587870934119984, 51.189430279724725, 51.79514187861014, 52.40501387947288,
    53.0190544071392, 53.637271562750364, 54.259673423945976, 54.88626804504493,
    55.517063457223934, 56.15206766869424, 56.79128866487574, 57.43473440856916,
    58.08241284012621, 58.734331877617365, 59.39049941699807, 60.05092333227251,
    60.715611475655585, 61.38457167773311, 62.057811747619894, 62.7353394731159,
    63.417162620860914, 64.10328893648692, 64.79372614476921, 65.48848194977529,
    66.18756403501224, 66.89098006357258, 67.59873767827808, 68.31084450182222,
    69.02730813691093, 69.74813616640164, 70.47333615344107, 71.20291564160104,
    71.93688215501312, 72.67524319850172, 73.41800625771542, 74.16517879925733,
    74.9167682708136, 75.67278210128072, 76.43322770089146, 77.1981124613393,
    77.96744375590167, 78.74122893956174, 79.51947534912904, 80.30219030335869,
    81.08938110306934, 81.88105503125999, 82.67721935322541, 83.4778813166706,
    84.28304815182372, 85.09272707154808, 85.90692527145302, 86.72564993000343,
    87.54890820862819, 88.3767072518277, 89.2090541872801, 90.04595612594655,
    90.88742016217518, 91.73345337380438, 92.58406282226491, 93.43925555268066,
    94.29903859396902, 95.16341895893969, 96.03240364439274, 96.9059996312159,
    97.78421388448044, 98.6670533535366, 99.55452497210776,  ]

  static func sanitizeRadians(_ angle: Double) -> Double {
    (angle + Double.pi * 8).truncatingRemainder(dividingBy: Double.pi * 2)
  }

  static func trueDelinearized(_ c: Double) -> Double {
    let n = c / 100.0
    let d = n <= 0.0031308 ? n * 12.92 : 1.055 * pow(n, 1.0 / 2.4) - 0.055
    return d * 255.0
  }

  static func chromaticAdaptation(_ c: Double) -> Double {
    let af = pow(abs(c), 0.42)
    return MathUtils.signum(c) * 400.0 * af / (af + 27.13)
  }

  static func hueOf(_ linrgb: [Double]) -> Double {
    let sd = MathUtils.matrixMultiply(linrgb, scaledDiscountFromLinrgb)
    let rA = chromaticAdaptation(sd[0]), gA = chromaticAdaptation(sd[1]), bA = chromaticAdaptation(sd[2])
    let a = (11.0 * rA + -12.0 * gA + bA) / 11.0
    let b = (rA + gA - 2.0 * bA) / 9.0
    return atan2(b, a)
  }

  static func areInCyclicOrder(_ a: Double, _ b: Double, _ c: Double) -> Bool {
    sanitizeRadians(b - a) < sanitizeRadians(c - a)
  }

  static func intercept(_ source: Double, _ mid: Double, _ target: Double) -> Double { (mid - source) / (target - source) }

  static func lerpPoint(_ s: [Double], _ t: Double, _ e: [Double]) -> [Double] {
    [s[0] + (e[0] - s[0]) * t, s[1] + (e[1] - s[1]) * t, s[2] + (e[2] - s[2]) * t]
  }

  static func setCoordinate(_ s: [Double], _ coordinate: Double, _ e: [Double], _ axis: Int) -> [Double] {
    lerpPoint(s, intercept(s[axis], coordinate, e[axis]), e)
  }

  static func isBounded(_ x: Double) -> Bool { 0.0 <= x && x <= 100.0 }

  static func nthVertex(_ y: Double, _ n: Int) -> [Double] {
    let kR = yFromLinrgb[0], kG = yFromLinrgb[1], kB = yFromLinrgb[2]
    let coordA = n % 4 <= 1 ? 0.0 : 100.0
    let coordB = n % 2 == 0 ? 0.0 : 100.0
    if n < 4 {
      let g = coordA, b = coordB, r = (y - g * kG - b * kB) / kR
      return isBounded(r) ? [r, g, b] : [-1, -1, -1]
    } else if n < 8 {
      let b = coordA, r = coordB, g = (y - r * kR - b * kB) / kG
      return isBounded(g) ? [r, g, b] : [-1, -1, -1]
    } else {
      let r = coordA, g = coordB, b = (y - r * kR - g * kG) / kB
      return isBounded(b) ? [r, g, b] : [-1, -1, -1]
    }
  }

  static func bisectToSegment(_ y: Double, _ targetHue: Double) -> ([Double], [Double]) {
    var left: [Double] = [-1, -1, -1], right = left
    var leftHue = 0.0, rightHue = 0.0
    var initialized = false, uncut = true
    for n in 0..<12 {
      let mid = nthVertex(y, n)
      if mid[0] < 0 { continue }
      let midHue = hueOf(mid)
      if !initialized {
        left = mid; right = mid; leftHue = midHue; rightHue = midHue; initialized = true
        continue
      }
      if uncut || areInCyclicOrder(leftHue, midHue, rightHue) {
        uncut = false
        if areInCyclicOrder(leftHue, targetHue, midHue) {
          right = mid; rightHue = midHue
        } else {
          left = mid; leftHue = midHue
        }
      }
    }
    return (left, right)
  }

  static func midpoint(_ a: [Double], _ b: [Double]) -> [Double] { [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2] }
  static func criticalPlaneBelow(_ x: Double) -> Int { Int((x - 0.5).rounded(.down)) }
  static func criticalPlaneAbove(_ x: Double) -> Int { Int((x - 0.5).rounded(.up)) }

  static func bisectToLimit(_ y: Double, _ targetHue: Double) -> [Double] {
    let segment = bisectToSegment(y, targetHue)
    var left = segment.0
    var leftHue = hueOf(left)
    var right = segment.1
    for axis in 0..<3 where left[axis] != right[axis] {
      var lPlane = -1, rPlane = 255
      if left[axis] < right[axis] {
        lPlane = criticalPlaneBelow(trueDelinearized(left[axis]))
        rPlane = criticalPlaneAbove(trueDelinearized(right[axis]))
      } else {
        lPlane = criticalPlaneAbove(trueDelinearized(left[axis]))
        rPlane = criticalPlaneBelow(trueDelinearized(right[axis]))
      }
      for _ in 0..<8 {
        if abs(rPlane - lPlane) <= 1 { break }
        let mPlane = Int((Double(lPlane + rPlane) / 2.0).rounded(.down))
        let mid = setCoordinate(left, criticalPlanes[mPlane], right, axis)
        let midHue = hueOf(mid)
        if areInCyclicOrder(leftHue, targetHue, midHue) {
          right = mid; rPlane = mPlane
        } else {
          left = mid; leftHue = midHue; lPlane = mPlane
        }
      }
    }
    return midpoint(left, right)
  }

  static func inverseChromaticAdaptation(_ adapted: Double) -> Double {
    let a = abs(adapted)
    let base = max(0, 27.13 * a / (400.0 - a))
    return MathUtils.signum(adapted) * pow(base, 1.0 / 0.42)
  }

  static func findResultByJ(_ hueRadians: Double, _ chroma: Double, _ y: Double) -> Int {
    var j = y.squareRoot() * 11.0
    let vc = ViewingConditions.standard
    let tInnerCoeff = 1 / pow(1.64 - pow(0.29, vc.n), 0.73)
    let eHue = 0.25 * (cos(hueRadians + 2.0) + 3.8)
    let p1 = eHue * (50000.0 / 13.0) * vc.nc * vc.ncb
    let hSin = sin(hueRadians), hCos = cos(hueRadians)
    for round in 0..<5 {
      let jn = j / 100.0
      let alpha = chroma == 0.0 || j == 0.0 ? 0.0 : chroma / jn.squareRoot()
      let t = pow(alpha * tInnerCoeff, 1.0 / 0.9)
      let ac = vc.aw * pow(jn, 1.0 / vc.c / vc.z)
      let p2 = ac / vc.nbb
      let gamma = 23.0 * (p2 + 0.305) * t / (23.0 * p1 + 11 * t * hCos + 108.0 * t * hSin)
      let a = gamma * hCos, b = gamma * hSin
      let rA = (460.0 * p2 + 451.0 * a + 288.0 * b) / 1403.0
      let gA = (460.0 * p2 - 891.0 * a - 261.0 * b) / 1403.0
      let bA = (460.0 * p2 - 220.0 * a - 6300.0 * b) / 1403.0
      let linrgb = MathUtils.matrixMultiply([inverseChromaticAdaptation(rA), inverseChromaticAdaptation(gA),
                                             inverseChromaticAdaptation(bA)], linrgbFromScaledDiscount)
      if linrgb[0] < 0 || linrgb[1] < 0 || linrgb[2] < 0 { return 0 }
      let fnj = yFromLinrgb[0] * linrgb[0] + yFromLinrgb[1] * linrgb[1] + yFromLinrgb[2] * linrgb[2]
      if fnj <= 0 { return 0 }
      if round == 4 || abs(fnj - y) < 0.002 {
        if linrgb[0] > 100.01 || linrgb[1] > 100.01 || linrgb[2] > 100.01 { return 0 }
        return ColorUtils.argbFromLinrgb(linrgb)
      }
      j = j - (fnj - y) * j / (2 * fnj)
    }
    return 0
  }

  static func solveToInt(_ hueDegrees: Double, _ chroma: Double, _ lstar: Double) -> Int {
    if chroma < 0.0001 || lstar < 0.0001 || lstar > 99.9999 { return ColorUtils.argbFromLstar(lstar) }
    let hue = MathUtils.sanitizeDegreesDouble(hueDegrees)
    let hueRadians = hue / 180 * Double.pi
    let y = ColorUtils.yFromLstar(lstar)
    let exact = findResultByJ(hueRadians, chroma, y)
    if exact != 0 { return exact }
    return ColorUtils.argbFromLinrgb(bisectToLimit(y, hueRadians))
  }
}

// MARK: - HCT

/// Hue, chroma, tone: Material's perceptual color space.
struct Hct {
  private(set) var argb: Int
  private(set) var hue: Double
  private(set) var chroma: Double
  private(set) var tone: Double

  init(argb: Int) {
    self.argb = argb
    let cam = Cam16.fromInt(argb)
    hue = cam.hue
    chroma = cam.chroma
    tone = ColorUtils.lstarFromArgb(argb)
  }

  static func from(_ hue: Double, _ chroma: Double, _ tone: Double) -> Hct {
    Hct(argb: HctSolver.solveToInt(hue, chroma, tone))
  }

  func toInt() -> Int { argb }

  static func isBlue(_ hue: Double) -> Bool { hue >= 250 && hue < 270 }
  static func isYellow(_ hue: Double) -> Bool { hue >= 105 && hue < 125 }
  static func isCyan(_ hue: Double) -> Bool { hue >= 170 && hue < 207 }
}
