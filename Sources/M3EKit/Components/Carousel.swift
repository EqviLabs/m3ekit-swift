// SwiftUI port of the M3 carousels (carousel/Carousel.kt, Keylines.kt): multi-browse, hero and
// uncontained. Items move through "keylines" that set their masked width, so they shrink as
// they scroll toward the edges.
import SwiftUI

public struct M3ECarouselItem: Equatable {
  /// Image: anything `M3EIcon` accepts as a custom image (`"image:{json}"` / `"asset:Name"`), or a URL.
  public var image: String
  public var title: String?
  public var accessibilityLabel: String?

  public init(image: String, title: String? = nil, accessibilityLabel: String? = nil) {
    self.image = image
    self.title = title
    self.accessibilityLabel = accessibilityLabel
  }
}

public enum M3ECarouselLayout: String, CaseIterable, Sendable {
  /// Large, medium and small items: browse many at once.
  case multiBrowse
  /// One large item and a small peek of the next.
  case hero
  /// Fixed-width items that scroll past the edge.
  case uncontained
}

/// M3 carousel.
///
///     M3ECarousel(items: photos.map { .init(image: $0.url, title: $0.name) }, preferredItemWidth: 186) { i in open(i) }
public struct M3ECarousel: View {
  let items: [M3ECarouselItem]
  let layout: M3ECarouselLayout
  let preferredItemWidth: CGFloat
  let itemSpacing: CGFloat
  let height: CGFloat
  let overrides: M3EOverrides
  let onItemPress: (Int) -> Void

  @Environment(\.m3eTheme) private var theme
  @State private var offset: CGFloat = 0
  @State private var dragStart: CGFloat?

  /// - preferredItemWidth: width of large items (multi-browse / uncontained).
  public init(items: [M3ECarouselItem], layout: M3ECarouselLayout = .multiBrowse, preferredItemWidth: CGFloat = 186,
              itemSpacing: CGFloat = 8, height: CGFloat = 221, overrides: M3EOverrides = M3EOverrides(),
              onItemPress: @escaping (Int) -> Void = { _ in }) {
    self.items = items
    self.layout = layout
    self.preferredItemWidth = preferredItemWidth
    self.itemSpacing = itemSpacing
    self.height = height
    self.overrides = overrides
    self.onItemPress = onItemPress
  }

  public var body: some View {
    GeometryReader { geo in
      let width = geo.size.width
      let keylines = M3ECarouselKeylines(layout: layout, viewport: width, preferred: preferredItemWidth, gap: itemSpacing)
      let step = keylines.large + itemSpacing
      let maxOffset = max(0, CGFloat(items.count - 1) * step - (layout == .uncontained ? max(0, width - keylines.large) : 0))
      M3ECarouselLayer(items: items, keylines: keylines, offset: offset, height: height,
                       radius: overrides.cornerRadius ?? theme.shapes.extraLarge, theme: theme, onItemPress: onItemPress)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 8)
          .onChanged { g in
            let start = dragStart ?? offset
            if dragStart == nil { dragStart = offset }
            var next = start - g.translation.width
            // Rubber-band past the ends.
            if next < 0 { next /= 3 } else if next > maxOffset { next = maxOffset + (next - maxOffset) / 3 }
            offset = next
          }
          .onEnded { g in
            let start = dragStart ?? offset
            dragStart = nil
            let projected = start - g.predictedEndTranslation.width
            var target = (projected / step).rounded() * step
            if layout == .uncontained { target = projected }
            target = min(max(target, 0), maxOffset)
            withAnimation(theme.motion.defaultSpatial.animation) { offset = target }
          })
    }
    .frame(height: height)
    .clipped()
    .accessibilityElement(children: .contain)
  }
}

/// Keylines: where each item's center sits and how wide its mask is, per scroll position.
struct M3ECarouselKeylines {
  struct Keyline { var size: CGFloat; var center: CGFloat }
  let large: CGFloat
  let gap: CGFloat
  let lines: [Keyline]
  let contained: Bool

  init(layout: M3ECarouselLayout, viewport w: CGFloat, preferred: CGFloat, gap: CGFloat) {
    self.gap = gap
    let small: CGFloat = 40
    switch layout {
    case .uncontained:
      large = min(preferred, w)
      contained = false
      lines = []
      return
    case .hero:
      large = max(w - small - gap, small)
      contained = true
      var x: CGFloat = 0
      var l: [Keyline] = [Keyline(size: small, center: -gap - small / 2)]
      l.append(Keyline(size: large, center: large / 2)); x = large + gap
      l.append(Keyline(size: small, center: x + small / 2))
      l.append(Keyline(size: small, center: w + gap + small / 2))
      lines = l
    case .multiBrowse:
      contained = true
      var big = min(preferred, w - small - gap)
      var count = max(1, Int((w - small - gap * 2) / (big + gap)))
      var medium = w - small - CGFloat(count) * big - CGFloat(count + 1) * gap
      if medium < small + 16 && count > 1 {
        count -= 1
        medium = w - small - CGFloat(count) * big - CGFloat(count + 1) * gap
      }
      if medium > big { big = (w - small - gap * 2 - medium) / CGFloat(count) }
      medium = min(max(medium, small), big)
      large = big
      var l: [Keyline] = [Keyline(size: small, center: -gap - small / 2)]
      var x: CGFloat = 0
      for _ in 0..<count { l.append(Keyline(size: big, center: x + big / 2)); x += big + gap }
      l.append(Keyline(size: medium, center: x + medium / 2)); x += medium + gap
      l.append(Keyline(size: small, center: x + small / 2))
      l.append(Keyline(size: small, center: w + gap + small / 2))
      lines = l
    }
  }

  /// Masked width and on-screen center for an item whose unmasked center is `u`.
  func place(_ u: CGFloat) -> (size: CGFloat, center: CGFloat) {
    guard contained, lines.count >= 2 else { return (large, u) }
    let step = large + gap
    // Unmasked centers of the keylines: the first focal keyline is at large / 2.
    func uc(_ i: Int) -> CGFloat { large / 2 + CGFloat(i - 1) * step }
    if u <= uc(0) {
      return (lines[0].size, lines[0].center - (uc(0) - u))
    }
    let last = lines.count - 1
    if u >= uc(last) {
      return (lines[last].size, lines[last].center + (u - uc(last)))
    }
    for i in 0..<last where u <= uc(i + 1) {
      let t = (u - uc(i)) / (uc(i + 1) - uc(i))
      let a = lines[i], b = lines[i + 1]
      return (a.size + (b.size - a.size) * t, a.center + (b.center - a.center) * t)
    }
    return (large, u)
  }
}

/// The item layer, animatable on the scroll offset so snapping animates every frame.
struct M3ECarouselLayer: View, Animatable {
  let items: [M3ECarouselItem]
  let keylines: M3ECarouselKeylines
  var offset: CGFloat
  let height: CGFloat
  let radius: CGFloat
  let theme: M3ETheme
  let onItemPress: (Int) -> Void

  var animatableData: CGFloat {
    get { offset }
    set { offset = newValue }
  }

  var body: some View {
    let step = keylines.large + keylines.gap
    ZStack(alignment: .topLeading) {
      ForEach(Array(items.enumerated()), id: \.offset) { i, item in
        let u = keylines.large / 2 + CGFloat(i) * step - offset
        let p = keylines.place(u)
        if p.center + p.size / 2 > -keylines.large && p.center - p.size / 2 < 4000 {
          M3ECarouselCell(item: item, fullWidth: keylines.large, maskWidth: p.size, height: height, radius: radius,
                          theme: theme) { onItemPress(i) }
            .position(x: p.center, y: height / 2)
        }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }
}

private struct M3ECarouselCell: View {
  let item: M3ECarouselItem
  let fullWidth: CGFloat
  let maskWidth: CGFloat
  let height: CGFloat
  let radius: CGFloat
  let theme: M3ETheme
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      ZStack(alignment: .bottomLeading) {
        M3ECarouselImage(source: item.image, theme: theme)
          .frame(width: fullWidth, height: height)
        if let title = item.title {
          Text(title)
            .m3eFont(theme.typography["titleMedium"])
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.5), radius: 4)
            .lineLimit(1)
            .padding(16)
            .frame(width: maskWidth, alignment: .leading)
            .frame(width: fullWidth, alignment: .center)
            .opacity(Double(min(max((maskWidth - 80) / 60, 0), 1)))
        }
      }
      .frame(width: fullWidth, height: height)
      .mask(RoundedRectangle(cornerRadius: min(radius, maskWidth / 2), style: .continuous).frame(width: maskWidth, height: height))
      .frame(width: maskWidth, height: height)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(item.accessibilityLabel ?? item.title ?? "Item")
  }
}

/// Loads a carousel image from a URL, `image:{json}` or `asset:` source and fills the frame.
struct M3ECarouselImage: View {
  let source: String
  let theme: M3ETheme
  @State private var image: M3EPlatformImage?

  private var imageSource: M3EImageSource? {
    if source.hasPrefix("image:") { return M3EImageSource(json: String(source.dropFirst(6))) }
    if source.hasPrefix("asset:") { return nil }
    return M3EImageSource(json: "{\"uri\":\(String(reflecting: source)),\"tint\":false}")
  }

  var body: some View {
    ZStack {
      theme.colors.surfaceContainerHighest
      if source.hasPrefix("asset:") {
        Image(String(source.dropFirst(6))).resizable().scaledToFill()
      } else if let image = image ?? imageSource.flatMap({ M3EImageLoader.shared.cached($0) }) {
        #if canImport(UIKit)
        Image(uiImage: image).resizable().scaledToFill()
        #else
        Image(nsImage: image).resizable().scaledToFill()
        #endif
      }
    }
    .clipped()
    .task(id: source) {
      if let s = imageSource { image = await M3EImageLoader.shared.load(s) }
    }
  }
}
