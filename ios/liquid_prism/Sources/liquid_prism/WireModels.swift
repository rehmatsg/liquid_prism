@preconcurrency import Flutter
import UIKit

@MainActor let methodNotImplemented: NSObject = FlutterMethodNotImplemented

extension FlutterError {
  static func invalidArguments(_ message: String) -> FlutterError {
    FlutterError(code: "INVALID_ARGS", message: message, details: nil)
  }
}

extension UIColor {
  convenience init(argb: Int) {
    let a = CGFloat((argb >> 24) & 0xFF) / 255.0
    let r = CGFloat((argb >> 16) & 0xFF) / 255.0
    let g = CGFloat((argb >> 8) & 0xFF) / 255.0
    let b = CGFloat(argb & 0xFF) / 255.0
    self.init(red: r, green: g, blue: b, alpha: a)
  }
}

extension MenuIcon {
  init?(wire value: Any?) {
    guard let map = value as? [String: Any],
          let kind = map.string("kind") else { return nil }
    switch kind {
    case "sfSymbol":
      guard let name = map.string("name") else { return nil }
      let palette = (map["palette"] as? [NSNumber])?.map { UIColor(argb: $0.intValue) } ?? []
      self = .sfSymbol(
        SFSymbolIcon(
          name: name,
          weight: map.enumValue("weight"),
          scale: map.enumValue("scale"),
          renderingMode: map.enumValue("renderingMode", default: .automatic),
          palette: palette
        )
      )
    case "image":
      guard let bytes = (map["bytes"] as? FlutterStandardTypedData)?.data else { return nil }
      let rawScale = map.cgFloat("scale")
      let scale = rawScale.flatMap { $0.isFinite && $0 >= 1 ? $0 : nil } ?? 1
      guard let image = UIImage(data: bytes, scale: scale) else { return nil }
      self = .image(image, templated: map.bool("templated", default: false))
    default:
      return nil
    }
  }
}

extension MenuOptions {
  init(wire map: [String: Any]) {
    self.init(
      isDestructive: map.bool("destructive", default: false),
      singleSelection: map.bool("singleSelection", default: false),
      displayAsPalette: map.bool("palette", default: false)
    )
  }
}

extension MenuAction {
  init?(wire map: [String: Any]) {
    guard let id = map.string("id"),
          let title = map.string("title") else { return nil }
    self.init(
      id: id,
      title: title,
      subtitle: map.string("subtitle"),
      image: MenuIcon(wire: map["icon"]),
      state: map.enumValue("state", default: .off),
      isDestructive: map.bool("destructive", default: false),
      isDisabled: map.bool("disabled", default: false),
      isHidden: map.bool("hidden", default: false),
      keepsMenuPresented: map.bool("keepsMenuPresented", default: false),
      discoverabilityTitle: map.string("discoverabilityTitle")
    )
  }
}

extension MenuElement {
  static func wire(
    _ value: Any?,
    deferred makeDeferred: (String) -> MenuDeferred
  ) -> MenuElement? {
    guard let map = value as? [String: Any],
          let type = map.string("type") else { return nil }
    switch type {
    case "action":
      return MenuAction(wire: map).map(MenuElement.action)
    case "submenu":
      return MenuSpec(wire: map["menu"], deferred: makeDeferred).map(MenuElement.submenu)
    case "section":
      return MenuSpec(wire: map["menu"], deferred: makeDeferred).map(MenuElement.section)
    case "divider":
      return .divider
    case "deferred":
      return map.string("id").map {
        var deferred = makeDeferred($0)
        deferred.subtitle = map.string("subtitle")
        return .deferred(deferred)
      }
    default:
      return nil
    }
  }
}

extension MenuSpec {
  init?(wire value: Any?, deferred makeDeferred: (String) -> MenuDeferred) {
    guard let map = value as? [String: Any] else { return nil }
    self.init(
      title: map.string("title") ?? "",
      subtitle: map.string("subtitle"),
      image: MenuIcon(wire: map["image"]),
      identifier: map.string("identifier"),
      options: MenuOptions(wire: (map["options"] as? [String: Any]) ?? [:]),
      preferredElementSize: map.enumValue("elementSize", default: .automatic),
      children: ((map["items"] as? [Any]) ?? []).compactMap {
        MenuElement.wire($0, deferred: makeDeferred)
      }
    )
  }
}
