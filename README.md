# M3EKit for SwiftUI

**Material 3 Expressive for native Apple apps.** It uses the same SwiftUI implementation as the
[`react-native-m3ekit`](https://github.com/m3ekit/react-native-m3ekit) iOS module, without React Native. It includes a line-by-line
Swift port of `androidx.graphics.shapes` (RoundedPolygon, Morph), all 35 `MaterialShapes`, and the
M3E spring motion tokens.

Supports iOS 16.4+, macOS 13.3+ and visionOS 1+. Has no dependencies.

> **M3EKit** ships for [SwiftUI](https://github.com/m3ekit/m3ekit-swift), [React Native](https://github.com/m3ekit/react-native-m3ekit) and [Flutter](https://github.com/m3ekit/m3ekit-flutter) (which also covers Windows, Linux and web). Docs: [m3ekit.dev](https://m3ekit.dev).

![M3EKit Gallery](.github/assets/hero.png)


## Install

Xcode: **File ▸ Add Package Dependencies…** and enter the repository URL. Or in `Package.swift`:

```swift
.package(url: "https://github.com/m3ekit/m3ekit-swift", from: "0.1.0"),
// target:
.product(name: "M3EKit", package: "m3ekit-swift"),
```


## Use

```swift
import M3EKit

struct ContentView: View {
  @State private var bold = false
  @State private var range: Set<Int> = [0]
  @State private var fabOpen = false

  var body: some View {
    VStack(spacing: 16) {
      M3EButton("Continue", icon: "arrow_forward", size: .medium) { next() }
      M3EToggleButton("Bold", icon: "format_bold", isOn: $bold)
      M3EIconButton("star", variant: .filled) { favorite() }
      M3EButtonGroup(items: [.init("Day"), .init("Week"), .init("Month")], selection: $range)
      M3ESplitButton("Send", menuItems: [.init("Schedule send", icon: "schedule") { schedule() }]) { send() }
      M3ELoadingIndicator()
      M3ELinearWavyProgressIndicator(progress: 0.6)
      M3EMaterialShape(bold ? .cookie9Sided : .circle).frame(width: 64)
    }
    .overlay(alignment: .bottomTrailing) {
      M3EFabMenu(isExpanded: $fabOpen, items: [
        .init("Reply", icon: "send") { reply() },
        .init("Share", icon: "share") { share() },
      ])
      .padding()
    }
  }
}
```

| Component | Types |
| --- | --- |
| Buttons | `M3EButton`, `M3EToggleButton` — sizes `.extraSmall`…`.extraLarge`; variants `.filled .tonal .elevated .outlined .text`; shape `.round .square` |
| Icon buttons | `M3EIconButton`, `M3EIconToggleButton` — variants `.standard .filled .tonal .outlined`; width `.narrow .standard .wide` |
| FAB | `M3EFab`, `M3EExtendedFab` (springs between extended and collapsed), `M3EFabMenu` |
| Groups | `M3EButtonGroup` (`.connected` / `.standard`; `.single`, `.multi` or action-only) |
| Split button | `M3ESplitButton` |
| Menu | `M3EMenu` (icon trigger) or `.m3eMenu(isPresented:items:)` on any view |
| Loading | `M3ELoadingIndicator` (indeterminate morphing, determinate, `contained:`) |
| Progress | `M3ELinearWavyProgressIndicator`, `M3ECircularWavyProgressIndicator` (`progress: nil` = indeterminate, `flat:` for the classic bar) |
| Shapes | `M3EMaterialShape` (spring morphing), `M3EShape` (35 cases, each a SwiftUI `Shape`: `.clipShape(M3EShape.cookie9Sided)`) |
| Selection | `M3ESwitch`, `M3ECheckbox` (incl. indeterminate), `M3ERadioButton` |
| Sliders | `M3ESlider` (XS–XL, centered, stops, inset icon, value label), `M3ERangeSlider` |
| Chips | `M3EChip` (`.assist`, `.filter`, `.input`, `.suggestion`) |
| Navigation | `M3ETabs`, `M3ENavigationBar`, `M3ENavigationRail` |
| Toolbars & app bars | `M3EFloatingToolbar`, `M3EDockedToolbar`, `M3ETopAppBar` (small, center, medium / large flexible via `collapsedFraction`) |
| Carousel | `M3ECarousel` (multi-browse, hero, uncontained) |
| Containers | `M3ECard`, `M3EListItem`, `M3EDivider`, `M3EBadge` / `.m3eBadge(_:)` |
| Input | `M3ETextField` (filled / outlined, floating label, counter), `M3ESearchBar` |
| Feedback | `.m3eDialog(...)`, `.m3eBottomSheet(...)`, `.m3eSnackbar(...)`, `.m3eTooltip(_:)` |

Use `.disabled(true)` to disable any control.

### Theming

One line, from a seed color (identical to `createTheme({ seedColor })` in the RN package):

```swift
ContentView().m3eTheme(seed: 0x006A6A, variant: .expressive)   // light + dark, follows the system
let theme = M3ETheme(seed: 0x006A6A, dark: true, variant: .vibrant, contrast: 0.5)
```

The seed schemes come from a Swift port of Material Color Utilities (2025 spec, all nine variants, contrast
levels); tests check it role-for-role against the JS library.


Without a theme, components use the M3 baseline palette and follow system light/dark.

```swift
let brand = M3ETheme(
  colors: M3EColorScheme([.primary: Color(m3eHex: 0x006A6A), .onPrimary: .white]),
  typography: .baseline(brandFontFamily: "Fraunces"),
  motion: .expressive // or .standard
)
let brandDark = M3ETheme(dark: true, colors: M3EColorScheme(dark: true, [.primary: Color(m3eHex: 0x4CDADA)]))

ContentView().m3eTheme(light: brand, dark: brandDark)   // or .m3eTheme(brand) for one theme in both appearances
```

- **Material Theme Builder:** `try M3ETheme.fromThemeBuilder(jsonData, dark: false)` reads an exported JSON file.
- **Shared with React Native:** `M3ETheme.from(json:)` reads the object returned by `createTheme()` in `react-native-m3ekit`.
- **Icons:** pass an SF Symbol / Material name, or `"asset:Name"` for an asset-catalog image.
- **Dynamic Type:** M3E text scales with the user's text size; turn it off for a subtree with `.m3eFontScaling(false)`.
- **Your own views:** read tokens with `@Environment(\.m3eTheme) var theme` (`theme.colors.surface`,
  `theme.shapes.large`, `theme.motion.fastSpatial.animation`). Use `.m3eTextStyle(.titleMedium)` for type roles.

### Beyond the tokens

Every interactive component takes `overrides:`. Any value you set there wins over the theme and size tokens:

```swift
M3EButton("Brand", overrides: .init(containerColor: .orange, contentColor: .white, cornerRadius: 6, pressedCornerRadius: 18)) {}
M3EButton("Tall", overrides: .init(height: 64, paddingHorizontal: 36, fontSize: 20, fontWeight: .bold)) {}
M3EIconButton("star", overrides: .init(containerColor: .yellow, cornerRadius: 8, iconSize: 28)) {}
```

### Icons

Pass Material Symbols names (`"add"`, `"favorite"`, `"arrow_back"`). They map to SF Symbols. A name
that contains `.` (`"heart.fill"`) is used as an SF Symbol directly. `M3EIcon("edit")` is available
for your own views.

## Platform notes

- **iOS:** menus draw in a window-level overlay (no popover arrow, never clipped). Presses trigger light haptics.
- **macOS / visionOS:** menus open in a popover. There are no haptics.
- Continuous animations pause when their view disappears or the scene goes to the background, and are capped at 60 fps.

## Performance

Measured with release builds of the macOS gallery app (Apple silicon):

- **Idle costs nothing.** Settled components do no per-frame work: static screens measure 0% CPU.
- **Spinning shapes are free for your app.** `M3EMaterialShape(spinDuration:)` runs the spin, and morphs while
  spinning, as Core Animation animations on a `CAShapeLayer`. The render server does the work; your process does not
  rebuild views or paths per frame. (A single spinning logo used to cost ~15% CPU through a SwiftUI `TimelineView`.)
- **Wavy progress stops when it stops moving.** A flat bar, zero amplitude or a finished transition pauses its timeline.
- Morphs between shapes are matched once and cached; polygons are built once per shape.
- A moving wavy indicator costs roughly 5–6% CPU on a Mac (one `Canvas` redraw per frame). Keep only the indicators you
  need on screen.


## Development

```bash
swift build
swift test                                   # unit + off-screen render tests
M3E_SNAPSHOT_DIR=/tmp/m3e swift test         # also writes gallery PNGs (light + dark)
xcodebuild -scheme M3EKit -destination 'generic/platform=iOS Simulator' build
```

`Theme/BaselineColors.swift` is generated. Edit the tokens in `react-native/src/tokens/baseline.ts`,
then run `npm run gen:tokens` in `react-native/`. That one command updates both packages.

## License

MIT © 2026 [EqviLabs](https://eqvilabs.com). Code ported from AndroidX and Material Color Utilities keeps its
Apache 2.0 license headers; see [NOTICE](NOTICE).

Material Design is a trademark of Google LLC. This project is not affiliated with or endorsed by Google.

"M3EKit" and the M3EKit logo are trademarks of EqviLabs. The MIT License covers the code, not the name: forks are
welcome, but please publish them under a different name and don't imply they are official.
