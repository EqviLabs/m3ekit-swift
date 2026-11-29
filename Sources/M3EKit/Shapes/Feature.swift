// Swift port of androidx.graphics.shapes.Feature
// Licensed under the Apache License, Version 2.0.

import Foundation

/// A section of a polygon outline: either an edge or a (convex/concave) corner.
public final class Feature {
  public enum Kind: Equatable {
    case edge
    case corner(convex: Bool)
  }

  public let cubics: [Cubic]
  public let kind: Kind

  init(cubics: [Cubic], kind: Kind) {
    self.cubics = cubics
    self.kind = kind
  }

  static func edge(_ cubics: [Cubic]) -> Feature { Feature(cubics: cubics, kind: .edge) }
  static func corner(_ cubics: [Cubic], convex: Bool = true) -> Feature {
    Feature(cubics: cubics, kind: .corner(convex: convex))
  }

  var isCorner: Bool {
    if case .corner = kind { return true }
    return false
  }

  var convex: Bool {
    if case .corner(let c) = kind { return c }
    return false
  }

  public var isIgnorableFeature: Bool { kind == .edge }
  public var isEdge: Bool { kind == .edge }
  public var isConvexCorner: Bool { kind == .corner(convex: true) }
  public var isConcaveCorner: Bool { kind == .corner(convex: false) }

  func transformed(_ f: PointTransformer) -> Feature {
    Feature(cubics: cubics.map { $0.transformed(f) }, kind: kind)
  }

  func reversed() -> Feature {
    let rev = cubics.reversed().map { $0.reverse() }
    switch kind {
    case .edge: return Feature(cubics: rev, kind: .edge)
    case .corner(let c): return Feature(cubics: rev, kind: .corner(convex: !c))
    }
  }
}
