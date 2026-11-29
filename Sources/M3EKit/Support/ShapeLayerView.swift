// A shape drawn by a CAShapeLayer. Continuous spinning and spring morphs run as Core Animation
// animations on the render server, so they cost (almost) no app CPU per frame, unlike a TimelineView
// that rebuilds the SwiftUI view and the morph path 60 times a second.
import QuartzCore
import SwiftUI
#if canImport(UIKit)
import UIKit
typealias M3EPlatformView = UIView
#else
import AppKit
typealias M3EPlatformView = NSView
#endif

final class M3EShapeLayerView: M3EPlatformView {
  private let shapeLayer = CAShapeLayer()
  private var morph: Morph?
  private var lastSize: CGSize = .zero
  private var spinDuration: Double = 0
  private var rotationDegrees: Double = 0
  private var paused = false
  private static let spinKey = "m3e.spin"

  override init(frame: CGRect) {
    super.init(frame: frame)
    #if canImport(UIKit)
    isUserInteractionEnabled = false
    layer.addSublayer(shapeLayer)
    #else
    wantsLayer = true
    layer?.addSublayer(shapeLayer)
    #endif
    shapeLayer.actions = ["path": NSNull(), "fillColor": NSNull(), "bounds": NSNull(), "position": NSNull(),
                          "transform": NSNull()]
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

  #if os(macOS)
  override var isFlipped: Bool { true } // same y-down geometry (and rotation direction) as UIKit
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
  override func layout() { super.layout(); relayout() }
  override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); updateSpin() }
  #else
  override func layoutSubviews() { super.layoutSubviews(); relayout() }
  override func didMoveToWindow() { super.didMoveToWindow(); updateSpin() }
  #endif

  /// Applies new values. A changed `shape` morphs from the previous one with `spring`.
  func update(from: M3EShape, to: M3EShape, morphing: Bool, color: CGColor, rotation: Double, spinDuration: Double,
              paused: Bool, spring: M3ESpring) {
    shapeLayer.fillColor = color
    let newMorph = M3EMaterialShape.morph(from, to)
    let changed = morph !== newMorph
    morph = newMorph
    if changed, morphing, bounds.width > 0 {
      animateMorph(spring: spring)
    } else if changed {
      shapeLayer.path = path(progress: 1)
    }
    if rotationDegrees != rotation || self.spinDuration != spinDuration || self.paused != paused {
      rotationDegrees = rotation
      self.spinDuration = spinDuration
      self.paused = paused
      updateSpin(restart: true)
    }
  }

  private func relayout() {
    guard bounds.size != lastSize else { return }
    lastSize = bounds.size
    shapeLayer.frame = bounds
    shapeLayer.path = path(progress: 1)
  }

  private func path(progress: Double) -> CGPath? {
    guard let morph, bounds.width > 0, bounds.height > 0 else { return nil }
    return MorphShape(morph: morph, progress: progress).path(in: CGRect(origin: .zero, size: bounds.size)).cgPath
  }

  /// Both ends of one Morph have the same cubic count, so Core Animation's linear path interpolation
  /// is exactly the Morph interpolation; a CASpringAnimation supplies the M3 spring.
  private func animateMorph(spring: M3ESpring) {
    guard let from = path(progress: 0), let to = path(progress: 1) else { return }
    let anim = CASpringAnimation(keyPath: "path")
    anim.mass = 1
    anim.stiffness = spring.stiffness
    anim.damping = 2 * spring.dampingRatio * spring.stiffness.squareRoot()
    anim.fromValue = from
    anim.toValue = to
    anim.duration = anim.settlingDuration
    shapeLayer.path = to
    shapeLayer.add(anim, forKey: "m3e.morph")
  }

  private func updateSpin(restart: Bool = false) {
    let base = rotationDegrees * .pi / 180
    if restart { shapeLayer.removeAnimation(forKey: Self.spinKey) }
    guard spinDuration > 0, !paused, window != nil else {
      shapeLayer.removeAnimation(forKey: Self.spinKey)
      shapeLayer.setAffineTransform(CGAffineTransform(rotationAngle: base))
      return
    }
    shapeLayer.setAffineTransform(.identity)
    guard shapeLayer.animation(forKey: Self.spinKey) == nil else { return }
    let spin = CABasicAnimation(keyPath: "transform.rotation.z")
    spin.fromValue = base
    spin.toValue = base + 2 * .pi
    spin.duration = spinDuration
    spin.repeatCount = .infinity
    spin.isRemovedOnCompletion = false
    shapeLayer.add(spin, forKey: Self.spinKey)
  }
}

#if canImport(UIKit)
typealias M3EPlatformViewRepresentable = UIViewRepresentable
#else
typealias M3EPlatformViewRepresentable = NSViewRepresentable
#endif

/// SwiftUI wrapper around `M3EShapeLayerView`.
struct M3EShapeLayer: M3EPlatformViewRepresentable {
  var from: M3EShape
  var to: M3EShape
  var morphing: Bool
  var color: Color
  var rotation: Double
  var spinDuration: Double
  var paused: Bool
  var spring: M3ESpring

  private func apply(_ view: M3EShapeLayerView, _ env: EnvironmentValues) {
    let cg: CGColor
    if #available(iOS 17, macOS 14, visionOS 1, *) {
      cg = color.resolve(in: env).cgColor
    } else {
      #if canImport(UIKit)
      cg = UIColor(color).cgColor
      #else
      cg = NSColor(color).cgColor
      #endif
    }
    view.update(from: from, to: to, morphing: morphing, color: cg, rotation: rotation, spinDuration: spinDuration,
                paused: paused, spring: spring)
  }

  #if canImport(UIKit)
  func makeUIView(context: Context) -> M3EShapeLayerView { M3EShapeLayerView(frame: .zero) }
  func updateUIView(_ view: M3EShapeLayerView, context: Context) { apply(view, context.environment) }
  #else
  func makeNSView(context: Context) -> M3EShapeLayerView { M3EShapeLayerView(frame: .zero) }
  func updateNSView(_ view: M3EShapeLayerView, context: Context) { apply(view, context.environment) }
  #endif
}
