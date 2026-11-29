import SwiftUI
import XCTest
@testable import M3EKit

/// Renders every component off-screen. Set M3E_SNAPSHOT_DIR to also write PNGs for a visual check.
@MainActor
final class RenderTests: XCTestCase {
  private struct Gallery: View {
    @State var on = true
    @State var off = false
    @State var selection: Set<Int> = [1]
    @State var menuOpen = false

    var body: some View {
      VStack(alignment: .leading, spacing: 16) {
        HStack(spacing: 8) {
          M3EButton("Filled", icon: "add") {}
          M3EButton("Tonal", variant: .tonal) {}
          M3EButton("Outlined", variant: .outlined) {}
          M3EButton("Text", variant: .text) {}
          M3EButton("Elevated", variant: .elevated) {}
        }
        HStack(spacing: 8) {
          M3EButton("XS", size: .extraSmall) {}
          M3EButton("Medium", icon: "arrow_forward", size: .medium) {}
          M3EButton("Square", size: .medium, shape: .square) {}
          M3EToggleButton("On", icon: "check", isOn: $on)
          M3EToggleButton("Off", isOn: $off)
          M3EButton("Disabled") {}.disabled(true)
        }
        HStack(spacing: 8) {
          M3EIconButton("star") {}
          M3EIconButton("star", variant: .filled) {}
          M3EIconButton("star", variant: .tonal) {}
          M3EIconButton("star", variant: .outlined) {}
          M3EIconToggleButton("favorite_border", checkedIcon: "favorite", isOn: $on, variant: .tonal)
          M3EMenu(items: [.init("Edit", icon: "edit") {}])
        }
        M3EButtonGroup(items: [.init("Day"), .init("Week"), .init("Month")], selection: $selection)
        M3EButtonGroup(items: [.init("A"), .init("B"), .init("C")], selection: $selection, type: .standard)
        HStack(spacing: 12) {
          M3ESplitButton("Send", icon: "send", menuItems: [.init("Schedule", icon: "schedule") {}]) {}
          M3ESplitButton("Tonal", variant: .tonal) {}
        }
        HStack(spacing: 16) {
          M3EFab("edit") {}
          M3EFab("edit", size: .medium, color: .tertiaryContainer) {}
          M3EFab("edit", size: .large, color: .primary) {}
          M3EExtendedFab("edit", label: "Compose") {}
        }
        HStack(spacing: 16) {
          M3ELoadingIndicator(progress: 0.3)
          M3ELoadingIndicator(progress: 0.7, contained: true)
          M3ECircularWavyProgressIndicator(progress: 0.6)
          M3ECircularWavyProgressIndicator(progress: 0.6, flat: true)
        }
        M3ELinearWavyProgressIndicator(progress: 0.5).frame(width: 300)
        M3ELinearWavyProgressIndicator(progress: 0.5, flat: true).frame(width: 300)
        HStack(spacing: 8) {
          ForEach(M3EShape.allCases.prefix(12), id: \.self) { s in
            M3EMaterialShape(s).frame(width: 36, height: 36)
          }
        }
        HStack(spacing: 8) {
          ForEach(M3EShape.allCases.dropFirst(12).prefix(12), id: \.self) { s in
            s.fill(Color.orange).frame(width: 36, height: 36)
          }
        }
        Text("Headline").m3eTextStyle(.headlineSmall)
        M3EFabMenu(isExpanded: $menuOpen, items: [.init("Reply", icon: "send") {}])
      }
      .padding(24)
    }
  }

  func testRenderGalleryLightAndDark() throws {
    for dark in [false, true] {
      let view = Gallery()
        .background(dark ? Color(m3eHex: 0x141218) : Color(m3eHex: 0xFEF7FF))
        .environment(\.colorScheme, dark ? .dark : .light)
      let renderer = ImageRenderer(content: view)
      renderer.scale = 2
      let image = try XCTUnwrap(renderer.cgImage, "render failed")
      XCTAssertGreaterThan(image.width, 400)
      if let dir = ProcessInfo.processInfo.environment["M3E_SNAPSHOT_DIR"] {
        let url = URL(fileURLWithPath: dir).appendingPathComponent(dark ? "gallery-dark.png" : "gallery-light.png")
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(dest, image, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
      }
    }
  }

  func testCustomThemeApplies() throws {
    let theme = M3ETheme(colors: M3EColorScheme([.primary: Color(m3eHex: 0x006A6A)]))
    let renderer = ImageRenderer(content: M3EButton("Teal") {}.m3eTheme(theme))
    XCTAssertNotNil(renderer.cgImage)
  }
}
