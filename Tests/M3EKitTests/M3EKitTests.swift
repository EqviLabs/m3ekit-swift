import SwiftUI
import XCTest
@testable import M3EKit

final class M3EKitTests: XCTestCase {
  func testBaselineHas49Roles() {
    XCTAssertEqual(M3EColorRole.allCases.count, 49)
    XCTAssertEqual(BaselineColors.light.count, 49)
    XCTAssertEqual(BaselineColors.dark.count, 49)
  }

  func testBaselinePrimary() {
    XCTAssertEqual(M3EColorScheme.baselineLight.primary, Color(m3eHex: 0x6750A4))
    XCTAssertEqual(M3EColorScheme.baselineDark.primary, Color(m3eHex: 0xD0BCFF))
  }

  func testHexParsing() {
    XCTAssertEqual(Color(m3eString: "#fff"), Color(m3eHex: 0xFFFFFF))
    XCTAssertEqual(Color(m3eString: "#006A6A"), Color(m3eHex: 0x006A6A))
    XCTAssertNotNil(Color(m3eString: "#006A6A80"))
    XCTAssertNil(Color(m3eString: "006A6A"))
    XCTAssertNil(Color(m3eString: "#12345"))
  }

  func testColorOverrides() {
    var scheme = M3EColorScheme(dark: false, [.primary: .red])
    XCTAssertEqual(scheme.primary, .red)
    XCTAssertEqual(scheme.onPrimary, M3EColorScheme.baselineLight.onPrimary)
    scheme.tertiary = .green
    XCTAssertEqual(scheme[.tertiary], .green)
    XCTAssertEqual(scheme[name: "tertiary"], .green)
    XCTAssertNil(scheme[name: "notARole"])
  }

  func testThemeFromRNJSON() {
    let theme = M3ETheme.from(json: [
      "dark": true,
      "colors": ["primary": "#112233"],
      "typography": ["bodyLarge": ["fontSize": 18, "fontWeight": "700"]],
      "shapes": ["medium": 10],
      "motion": ["fastSpatial": ["dampingRatio": 0.5, "stiffness": 900]],
    ])
    XCTAssertTrue(theme.dark)
    XCTAssertEqual(theme.colors.primary, Color(m3eHex: 0x112233))
    XCTAssertEqual(theme.colors.surface, M3EColorScheme.baselineDark.surface)
    XCTAssertEqual(theme.typography[.bodyLarge].fontSize, 18)
    XCTAssertEqual(theme.typography[.bodyLarge].fontWeight, .bold)
    XCTAssertEqual(theme.typography[.bodyLarge].lineHeight, 24)
    XCTAssertEqual(theme.shapes.medium, 10)
    XCTAssertEqual(theme.motion.fastSpatial, M3ESpring(dampingRatio: 0.5, stiffness: 900))
    XCTAssertEqual(theme.motion.defaultSpatial, M3EMotionScheme.expressive.defaultSpatial)
  }

  func testThemeBuilderExport() throws {
    let json = ##"{"schemes":{"light":{"primary":"#415F91","onPrimary":"#FFFFFF"},"dark":{"primary":"#AAC7FF"}}}"##
    let light = try M3ETheme.fromThemeBuilder(Data(json.utf8), dark: false)
    let dark = try M3ETheme.fromThemeBuilder(Data(json.utf8), dark: true)
    XCTAssertEqual(light.colors.primary, Color(m3eHex: 0x415F91))
    XCTAssertEqual(dark.colors.primary, Color(m3eHex: 0xAAC7FF))
    XCTAssertTrue(dark.dark)
  }

  func testTypographyFamilies() {
    let t = M3ETypography.baseline(brandFontFamily: "Brand", plainFontFamily: "Plain")
    XCTAssertEqual(t[.displayLarge].fontFamily, "Brand")
    XCTAssertEqual(t[.titleSmall, emphasized: true].fontFamily, "Brand")
    XCTAssertEqual(t[.bodyMedium].fontFamily, "Plain")
    XCTAssertEqual(t[.titleMedium, emphasized: true].fontWeight, .bold)
  }

  func testAllShapesBuild() {
    XCTAssertEqual(M3EShape.allCases.count, 35)
    XCTAssertEqual(Set(M3EShape.allCases.map(\.rawValue)), Set(MaterialShapes.names))
    let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
    for shape in M3EShape.allCases {
      let b = shape.path(in: rect).boundingRect
      XCTAssertFalse(b.isEmpty, "\(shape) is empty")
      XCTAssertLessThanOrEqual(b.width, 100.5, "\(shape)")
      XCTAssertLessThanOrEqual(b.height, 100.5, "\(shape)")
    }
  }

  func testMorphEndpointsMatchShapes() {
    let morph = Morph(M3EShape.circle.polygon, M3EShape.cookie9Sided.polygon)
    let rect = CGRect(x: 0, y: 0, width: 100, height: 100)
    let end = MorphShape(morph: morph, progress: 1).path(in: rect).boundingRect
    let target = M3EShape.cookie9Sided.path(in: rect).boundingRect
    XCTAssertEqual(end.width, target.width, accuracy: 1)
    XCTAssertEqual(end.height, target.height, accuracy: 1)
  }

  func testSpringCurve() {
    let s = SpringCurve(dampingRatio: 0.6, stiffness: 200)
    XCTAssertEqual(s.value(0), 0, accuracy: 1e-9)
    XCTAssertEqual(s.value(5), 1, accuracy: 1e-4)
    XCTAssertGreaterThan(s.duration(visibilityThreshold: 0.1), 0)
    let critical = SpringCurve(dampingRatio: 1, stiffness: 1600)
    XCTAssertEqual(critical.value(2), 1, accuracy: 1e-4)
  }

  func testIndeterminateLoaderState() {
    let (index, progress, _) = M3ELoadingIndicator.indeterminateState(t: 0, count: 7, reduceMotion: false)
    XCTAssertEqual(index, 0)
    XCTAssertEqual(progress, 0, accuracy: 1e-9)
    let reduced = M3ELoadingIndicator.indeterminateState(t: 3, count: 7, reduceMotion: true)
    XCTAssertEqual(reduced.0, 0)
    XCTAssertEqual(reduced.1, 0)
  }

  func testOverrideRadius() {
    let o = M3EOverrides(cornerRadius: 6)
    XCTAssertEqual(o.radius(rest: 20, pressed: 8, checked: nil, isPressed: false, isChecked: false), 6)
    XCTAssertEqual(o.radius(rest: 20, pressed: 8, checked: nil, isPressed: true, isChecked: false), 6)
    let p = M3EOverrides(pressedCornerRadius: 18)
    XCTAssertEqual(p.radius(rest: 20, pressed: 8, checked: nil, isPressed: true, isChecked: false), 18)
    XCTAssertEqual(M3EOverrides().radius(rest: 20, pressed: 8, checked: 12, isPressed: false, isChecked: true), 12)
  }

  func testIconMapping() {
    XCTAssertEqual(M3EIconMap.sfSymbol("add"), "plus")
    XCTAssertEqual(M3EIconMap.sfSymbol("heart.fill"), "heart.fill")
  }
}
