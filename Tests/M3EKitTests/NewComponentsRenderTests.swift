import SwiftUI
import XCTest
@testable import M3EKit

/// Renders the newer components off-screen (set M3E_SNAPSHOT_DIR to write PNGs).
@MainActor
final class NewComponentsRenderTests: XCTestCase {
  private struct Gallery: View {
    @State var on = true
    @State var off = false
    @State var value = 0.4
    @State var temp = 2.0
    @State var lo = 20.0
    @State var hi = 70.0
    @State var tab = 0
    @State var nav = 1
    @State var text = "ada@example.com"
    @State var empty = ""
    @State var rail = false

    var body: some View {
      VStack(alignment: .leading, spacing: 14) {
        HStack(spacing: 12) {
          M3ESwitch(isOn: $on)
          M3ESwitch(isOn: $off, icons: true)
          M3ECheckbox(isChecked: $on)
          M3ECheckbox(state: .indeterminate) {}
          M3ECheckbox(isChecked: $off, error: true)
          M3ERadioButton(selected: true) {}
          M3ERadioButton(selected: false) {}
        }
        M3ESlider(value: $value).frame(width: 340)
        M3ESlider(value: $value, size: .medium, icon: "volume_up").frame(width: 340)
        M3ESlider(value: $temp, in: -5...5, step: 1, centered: true).frame(width: 340)
        M3ERangeSlider(lower: $lo, upper: $hi, in: 0...100, step: 10).frame(width: 340)
        HStack(spacing: 8) {
          M3EChip("Directions", icon: "navigation") {}
          M3EChip("Vegan", kind: .filter, selected: true) {}
          M3EChip("Ada", kind: .input, icon: "person", onRemove: {}) {}
          M3EChip("Elevated", kind: .suggestion, elevated: true) {}
        }
        M3ETabs(items: [.init("Flights", icon: "flight"), .init("Trips"), .init("Explore", badge: "3")], selection: $tab)
          .frame(width: 400)
        M3ENavigationBar(items: [.init("Home", icon: "home"), .init("Inbox", icon: "inbox", badge: "12"),
                                 .init("Profile", icon: "person", badge: "")], selection: $nav)
          .frame(width: 400)
        HStack(spacing: 12) {
          M3EFloatingToolbar(items: [.init("format_bold", checked: true) {}, .init("format_italic") {}, .init("link") {}],
                             fab: .init("edit") {})
          M3EBadge("3")
          M3EBadge()
          M3EIcon("star", size: 24).m3eBadge("5")
        }
        M3EDockedToolbar(items: [.init("archive") {}, .init("delete") {}], fab: .init("reply") {}).frame(width: 400)
        M3ETopAppBar("Inbox", subtitle: "3 unread", variant: .medium, navigationIcon: .init("arrow_back") {},
                     actions: [.init("search") {}]).frame(width: 400)
        M3ETextField("Email", text: $text, supportingText: "We never share it", leadingIcon: "mail").frame(width: 400)
        M3ETextField("Password", text: $empty, variant: .outlined, error: "Required").frame(width: 400)
        M3ESearchBar(text: $empty, placeholder: "Search mail").frame(width: 400)
        HStack(spacing: 12) {
          M3ECard(variant: .elevated) { Text("Elevated").padding(16) }
          M3ECard(variant: .filled) { Text("Filled").padding(16) }
          M3ECard(variant: .outlined) { Text("Outlined").padding(16) }
        }
        .frame(width: 400)
        VStack(spacing: 0) {
          M3EListItem("Wi-Fi", supporting: "Home network", leadingIcon: "wifi", trailingText: "On")
          M3EDivider(inset: 56)
          M3EListItem("Notifications", leading: { M3EIcon("notifications") }, trailing: { M3ESwitch(isOn: $on) })
        }
        .frame(width: 400)
        HStack(spacing: 8) {
          M3EShape.cookie9Sided.fill(Color.orange).frame(width: 48, height: 48)
          M3ENavigationRail(items: [.init("Home", icon: "home"), .init("Saved", icon: "bookmark")], selection: $nav,
                            expanded: $rail, fab: .init("edit") {})
            .frame(height: 300)
        }
      }
      .padding(24)
    }
  }

  func testRenderNewComponents() throws {
    for dark in [false, true] {
      let view = Gallery()
        .m3eTheme(seed: 0x006A6A, variant: .expressive)
        .background(dark ? Color(m3eHex: 0x101414) : Color(m3eHex: 0xF4FBFA))
        .environment(\.colorScheme, dark ? .dark : .light)
      let renderer = ImageRenderer(content: view)
      renderer.scale = 2
      let image = try XCTUnwrap(renderer.cgImage, "render failed")
      XCTAssertGreaterThan(image.width, 400)
      if let dir = ProcessInfo.processInfo.environment["M3E_SNAPSHOT_DIR"] {
        let url = URL(fileURLWithPath: dir).appendingPathComponent(dark ? "new-dark.png" : "new-light.png")
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(dest, image, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
      }
    }
  }

  func testCarouselKeylines() {
    let k = M3ECarouselKeylines(layout: .multiBrowse, viewport: 360, preferred: 186, gap: 8)
    // First item at rest is large, at the start.
    let first = k.place(k.large / 2)
    XCTAssertEqual(first.size, k.large, accuracy: 0.5)
    XCTAssertEqual(first.center, k.large / 2, accuracy: 0.5)
    // Items further right shrink toward the small size.
    let later = k.place(k.large / 2 + 3 * (k.large + 8))
    XCTAssertLessThan(later.size, k.large)
  }
}
