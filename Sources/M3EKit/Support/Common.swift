import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Spring math (Compose-compatible)

/// Closed-form damped spring from 0 → 1 (initial velocity 0), as used by Compose `spring()`.
struct SpringCurve {
  let dampingRatio: Double
  let stiffness: Double

  /// Value at time `t` (seconds).
  func value(_ t: Double) -> Double {
    let w0 = stiffness.squareRoot()
    let z = dampingRatio
    if z < 1 {
      let r = -z * w0
      let wd = w0 * (1 - z * z).squareRoot()
      let c1 = -1.0
      let c2 = r / wd // (v0 - r * p0) / wd with p0 = -1, v0 = 0
      return 1 + exp(r * t) * (c1 * cos(wd * t) + c2 * sin(wd * t))
    } else if z == 1 {
      return 1 - exp(-w0 * t) * (1 + w0 * t)
    } else {
      let s = (z * z - 1).squareRoot()
      let r1 = -w0 * (z - s), r2 = -w0 * (z + s)
      let c2 = r1 / (r2 - r1)
      let c1 = -1.0 - c2
      return 1 + c1 * exp(r1 * t) + c2 * exp(r2 * t)
    }
  }

  /// Compose's settle-duration estimate for a unit move with a given visibility threshold.
  func duration(visibilityThreshold: Double) -> Double {
    let w0 = stiffness.squareRoot()
    let z = dampingRatio
    let p0 = -1.0 / visibilityThreshold
    if z < 1 {
      let r = -z * w0
      let wd = w0 * (1 - z * z).squareRoot()
      let c2 = (0 - r * p0) / wd
      let c = (p0 * p0 + c2 * c2).squareRoot()
      return log(1 / c) / r
    }
    // Critically / over-damped: step until the displacement settles.
    var t = 0.0
    while t < 5 {
      if abs(1 - value(t)) * (1 / visibilityThreshold) < 1 { return t }
      t += 1.0 / 240
    }
    return t
  }
}

/// Cubic-bezier easing (CSS / Compose `CubicBezierEasing`).
struct CubicBezier {
  let x1: Double, y1: Double, x2: Double, y2: Double

  static let standard = CubicBezier(x1: 0.2, y1: 0, x2: 0, y2: 1)
  static let emphasizedAccelerate = CubicBezier(x1: 0.3, y1: 0, x2: 0.8, y2: 0.15)
  static let emphasizedDecelerate = CubicBezier(x1: 0.05, y1: 0.7, x2: 0.1, y2: 1)

  private func bez(_ t: Double, _ a: Double, _ b: Double) -> Double {
    let u = 1 - t
    return 3 * a * u * u * t + 3 * b * u * t * t + t * t * t
  }

  func callAsFunction(_ x: Double) -> Double {
    if x <= 0 { return 0 }
    if x >= 1 { return 1 }
    var lo = 0.0, hi = 1.0
    for _ in 0..<24 {
      let mid = (lo + hi) / 2
      if bez(mid, x1, x2) < x { lo = mid } else { hi = mid }
    }
    return bez((lo + hi) / 2, y1, y2)
  }
}

// MARK: - OS compatibility

extension View {
  /// `onChange` that works on iOS 16.4 / macOS 13.3 (new-value only).
  @ViewBuilder
  func m3eOnChange<V: Equatable>(of value: V, perform action: @escaping (V) -> Void) -> some View {
    if #available(iOS 17.0, macOS 14.0, *) {
      self.onChange(of: value) { _, new in action(new) }
    } else {
      self.onChange(of: value, perform: action)
    }
  }

  /// Symbol replace transition on iOS 17 / macOS 14+, no-op before.
  @ViewBuilder
  func m3eSymbolReplace() -> some View {
    if #available(iOS 17.0, macOS 14.0, *) {
      self.contentTransition(.symbolEffect(.replace))
    } else {
      self
    }
  }
}

// MARK: - Haptics

/// Light impact feedback on press, like Compose's ripple-plus-haptic M3E controls. iOS only.
enum M3EHaptics {
  static func tap() {
    #if os(iOS)
    UIImpactFeedbackGenerator(style: .light).impactOccurred()
    #endif
  }
}

// MARK: - Continuous animation gating

/// Frame-rate cap for continuous animations (ProMotion would otherwise run them at 120 Hz).
let m3eAnimationInterval: Double = 1.0 / 60.0

/// Pauses a continuous animation while the view is not on screen or its scene is not active.
struct M3EAnimationGate<Content: View>: View {
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.m3eAnimationPaused) private var externallyPaused
  @State private var appeared = false
  @ViewBuilder let content: (_ paused: Bool) -> Content

  var body: some View {
    content(!appeared || externallyPaused || scenePhase == .background)
      .onAppear { appeared = true }
      .onDisappear { appeared = false }
  }
}
