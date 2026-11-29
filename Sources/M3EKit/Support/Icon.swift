import SwiftUI

/// Cross-platform icon names. Material Symbols names map to SF Symbols on iOS;
/// any name containing "." (e.g. "heart.fill") is used as an SF Symbol directly.
public enum M3EIconMap {
  public static let table: [String: String] = [
    "add": "plus", "remove": "minus", "close": "xmark", "check": "checkmark", "done": "checkmark",
    "edit": "pencil", "delete": "trash", "share": "square.and.arrow.up", "favorite": "heart.fill",
    "favorite_border": "heart", "star": "star.fill", "star_border": "star", "search": "magnifyingglass",
    "settings": "gearshape", "menu": "line.3.horizontal", "more_vert": "ellipsis", "more_horiz": "ellipsis",
    "home": "house", "person": "person", "account_circle": "person.crop.circle", "mail": "envelope",
    "send": "paperplane", "camera": "camera", "photo": "photo", "image": "photo", "call": "phone",
    "phone": "phone", "chat": "bubble.left", "notifications": "bell", "bookmark": "bookmark",
    "bookmark_border": "bookmark", "download": "arrow.down.to.line", "upload": "arrow.up.to.line",
    "refresh": "arrow.clockwise", "info": "info.circle", "help": "questionmark.circle", "warning": "exclamationmark.triangle",
    "arrow_back": "arrow.left", "arrow_forward": "arrow.right", "arrow_upward": "arrow.up", "arrow_downward": "arrow.down",
    "keyboard_arrow_down": "chevron.down", "keyboard_arrow_up": "chevron.up", "chevron_left": "chevron.left",
    "chevron_right": "chevron.right", "arrow_drop_down": "chevron.down", "expand_more": "chevron.down",
    "expand_less": "chevron.up", "play_arrow": "play.fill", "pause": "pause.fill", "stop": "stop.fill",
    "skip_next": "forward.end.fill", "skip_previous": "backward.end.fill", "mic": "mic", "videocam": "video",
    "location_on": "mappin.and.ellipse", "map": "map", "calendar_today": "calendar", "schedule": "clock",
    "lock": "lock", "visibility": "eye", "visibility_off": "eye.slash", "shopping_cart": "cart",
    "attach_file": "paperclip", "link": "link", "content_copy": "doc.on.doc", "folder": "folder",
    "cloud": "cloud", "wifi": "wifi", "bluetooth": "dot.radiowaves.left.and.right", "brightness": "sun.max",
    "dark_mode": "moon", "light_mode": "sun.max", "palette": "paintpalette", "filter_list": "line.3.horizontal.decrease",
    "sort": "arrow.up.arrow.down", "thumb_up": "hand.thumbsup", "thumb_down": "hand.thumbsdown", "flag": "flag",
    "navigation": "location.north", "logout": "rectangle.portrait.and.arrow.right", "login": "person.badge.key",
    "add_circle": "plus.circle", "check_circle": "checkmark.circle", "cancel": "xmark.circle",
    "format_bold": "bold", "format_italic": "italic", "format_underlined": "underline", "undo": "arrow.uturn.backward",
    "redo": "arrow.uturn.forward", "alarm": "alarm", "event": "calendar", "work": "briefcase", "school": "graduationcap",
    "public": "globe", "language": "globe", "qr_code": "qrcode", "fingerprint": "touchid", "music_note": "music.note",
    "volume_up": "speaker.wave.2", "volume_off": "speaker.slash", "shuffle": "shuffle", "repeat": "repeat",
    "navigate_next": "chevron.right", "navigate_before": "chevron.left", "open_in_new": "arrow.up.right.square",
    "print": "printer", "save": "square.and.arrow.down", "sync": "arrow.triangle.2.circlepath", "tune": "slider.horizontal.3",
    "widgets": "square.grid.2x2", "playlist_add": "text.badge.plus", "queue_music": "music.note.list",
    "bedtime": "moon.zzz", "ac_unit": "snowflake", "bolt": "bolt.fill", "directions_run": "figure.run",
    "directions_walk": "figure.walk", "directions_bike": "bicycle", "self_improvement": "figure.mind.and.body",
    "local_fire_department": "flame", "water_drop": "drop", "archive": "archivebox", "inbox": "tray", "label": "tag",
    "restaurant": "fork.knife", "menu_open": "sidebar.left", "explore": "safari", "dashboard": "square.grid.2x2",
    "error": "exclamationmark.circle", "format_list_bulleted": "list.bullet", "grid_view": "square.grid.2x2",
    "photo_library": "photo.on.rectangle", "inventory": "shippingbox", "local_offer": "tag", "person_add": "person.badge.plus",
    "group": "person.2", "pets": "pawprint", "wb_sunny": "sun.max", "nightlight": "moon", "account_balance": "building.columns",
    "shopping_bag": "bag", "credit_card": "creditcard", "receipt": "doc.text", "history": "clock.arrow.circlepath",
    "expand_circle_down": "chevron.down.circle", "reply": "arrowshape.turn.up.left", "reply_all": "arrowshape.turn.up.left.2",
    "forward": "arrowshape.turn.up.right", "luggage": "suitcase", "mark_email_unread": "envelope.badge", "drafts": "envelope.open",
    "star_half": "star.leadinghalf.filled", "add_photo_alternate": "photo.badge.plus", "image_search": "photo.badge.magnifyingglass",
    "remove_circle": "minus.circle", "block": "nosign", "lock_open": "lock.open", "key": "key", "badge": "person.text.rectangle",
    "keyboard_arrow_left": "chevron.left", "keyboard_arrow_right": "chevron.right", "first_page": "chevron.left.to.line",
    "last_page": "chevron.right.to.line", "fullscreen": "arrow.up.left.and.arrow.down.right", "fullscreen_exit": "arrow.down.right.and.arrow.up.left",
 "drag_handle": "line.3.horizontal", "push_pin": "pin", "translate": "character.bubble",
 "local_cafe": "cup.and.saucer", "directions_car": "car", "flight": "airplane",
  ]

  public static func sfSymbol(_ name: String) -> String {
    if name.contains(".") { return name }
    return table[name] ?? name
  }
}

/// An icon. `name` is one of:
/// - a Material Symbols name (`"favorite"`) or an SF Symbol name (`"heart.fill"`),
/// - `"asset:Name"`: an image from the app's asset catalog,
/// - `"image:{json}"`: `{"uri": "...", "scale": 2, "tint": true}`, a local file or URL
///   (what the React Native package sends for `require('./icon.png')`).
/// Custom images are tinted with the foreground color unless `tint` is false.
public struct M3EIcon: View {
  let name: String
  let size: CGFloat

  public init(_ name: String, size: CGFloat = 24) {
    self.name = name
    self.size = size
  }

  init(name: String, size: CGFloat) {
    self.name = name
    self.size = size
  }

  public var body: some View {
    if name.hasPrefix("image:") {
      M3ERemoteIcon(source: M3EImageSource(json: String(name.dropFirst(6))), size: size)
    } else if name.hasPrefix("asset:") {
      Image(String(name.dropFirst(6)))
        .renderingMode(.template)
        .resizable()
        .scaledToFit()
        .frame(width: size, height: size)
    } else {
      Image(systemName: M3EIconMap.sfSymbol(name))
        .resizable()
        .scaledToFit()
        .font(.system(size: size, weight: .medium))
        .frame(width: size, height: size)
        // SF Symbols has no vertical ellipsis; Material's more_vert is the rotated one.
        .rotationEffect(.degrees(name == "more_vert" ? 90 : 0))
    }
  }
}

/// A custom icon image: `uri` is an http(s) URL, a `file://` URL / path, or a bundled image name.
struct M3EImageSource: Hashable {
  var uri: String
  var scale: CGFloat
  var tint: Bool

  init(json: String) {
    let raw = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any] ?? [:]
    uri = raw["uri"] as? String ?? ""
    scale = (raw["scale"] as? NSNumber).map { CGFloat(truncating: $0) } ?? 1
    tint = raw["tint"] as? Bool ?? true
  }
}

#if canImport(UIKit)
import UIKit
typealias M3EPlatformImage = UIImage
#elseif canImport(AppKit)
import AppKit
typealias M3EPlatformImage = NSImage
#endif

/// Loads and caches custom icon images.
final class M3EImageLoader {
  static let shared = M3EImageLoader()
  private let cache = NSCache<NSString, M3EPlatformImage>()

  func cached(_ source: M3EImageSource) -> M3EPlatformImage? {
    cache.object(forKey: source.uri as NSString)
  }

  func load(_ source: M3EImageSource) async -> M3EPlatformImage? {
    if let hit = cached(source) { return hit }
    let uri = source.uri
    var image: M3EPlatformImage?
    if uri.hasPrefix("http://") || uri.hasPrefix("https://"), let url = URL(string: uri) {
      if let (data, _) = try? await URLSession.shared.data(from: url) { image = Self.decode(data, scale: source.scale) }
    } else if uri.hasPrefix("file://"), let url = URL(string: uri) {
      if let data = try? Data(contentsOf: url) { image = Self.decode(data, scale: source.scale) }
    } else if uri.hasPrefix("/") {
      if let data = FileManager.default.contents(atPath: uri) { image = Self.decode(data, scale: source.scale) }
    } else {
      image = M3EPlatformImage(named: uri)
    }
    if let image { cache.setObject(image, forKey: uri as NSString) }
    return image
  }

  private static func decode(_ data: Data, scale: CGFloat) -> M3EPlatformImage? {
    #if canImport(UIKit)
    return UIImage(data: data, scale: max(scale, 1))
    #else
    return NSImage(data: data)
    #endif
  }
}

private struct M3ERemoteIcon: View {
  let source: M3EImageSource
  let size: CGFloat
  @State private var image: M3EPlatformImage?

  var body: some View {
    Group {
      if let image = image ?? M3EImageLoader.shared.cached(source) {
        #if canImport(UIKit)
        Image(uiImage: image).renderingMode(source.tint ? .template : .original).resizable().scaledToFit()
        #else
        Image(nsImage: image).renderingMode(source.tint ? .template : .original).resizable().scaledToFit()
        #endif
      } else {
        Color.clear
      }
    }
    .frame(width: size, height: size)
    .task(id: source) { image = await M3EImageLoader.shared.load(source) }
  }
}
