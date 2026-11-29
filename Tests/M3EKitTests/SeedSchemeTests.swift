import XCTest
@testable import M3EKit

/// The Swift port of Material Color Utilities must match the JS library role for role.
final class SeedSchemeTests: XCTestCase {
  func testMatchesJavaScriptForAllVariants() {
    var mismatches: [String] = []
    for f in seedFixtures {
      guard let variant = M3ESchemeVariant(rawValue: f.variant) else { return XCTFail("unknown variant \(f.variant)") }
      let roles = M3EColorScheme.seedArgb(argb: Int(f.seed | 0xFF00_0000), dark: f.dark, variant: variant, contrast: f.contrast)
      for (i, name) in seedFixtureRoles.enumerated() {
        guard let role = M3EColorRole(rawValue: name) else { continue }
        let got = UInt32(truncatingIfNeeded: roles[role]! & 0xFFFFFF)
        if got != f.colors[i] {
          mismatches.append(String(format: "%06X %@ %@ c=%.1f %@: got %06X want %06X", f.seed, f.variant,
                                   f.dark ? "dark" : "light", f.contrast, name, got, f.colors[i]))
        }
      }
    }
    XCTAssertTrue(mismatches.isEmpty, "\(mismatches.count) mismatches, e.g.\n" + mismatches.prefix(15).joined(separator: "\n"))
  }

  func testSeedHexInit() {
    XCTAssertEqual(M3EColorScheme(seedHex: "#006A6A"), M3EColorScheme(seed: 0x006A6A))
    XCTAssertEqual(M3EColorScheme(seedHex: "nope"), M3EColorScheme.baselineLight)
  }
}
