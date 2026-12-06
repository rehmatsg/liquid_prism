import UIKit

struct ColorPickerRequest {
  let pickerId: String
  let color: UIColor
  let supportsAlpha: Bool
  let title: String?
  let anchor: MenuAnchor
  let appearance: UIUserInterfaceStyle

  init?(wire map: [String: Any]?) {
    guard let map,
          let pickerId = map.string("pickerId"),
          let color = UIColor(wire: map["color"]),
          let anchor = MenuAnchor(wire: map["anchor"])
    else { return nil }
    self.pickerId = pickerId
    self.color = color
    self.supportsAlpha = map.bool("supportsAlpha", default: true)
    self.title = map.string("title")
    self.anchor = anchor
    switch map.string("appearance") {
    case "dark": appearance = .dark
    case "light": appearance = .light
    default: appearance = .unspecified
    }
  }
}

extension UIColor {
  convenience init?(wire value: Any?) {
    guard let list = value as? [Any], list.count == 4 else { return nil }
    let components = list.compactMap { ($0 as? NSNumber).map { CGFloat($0.doubleValue) } }
    guard components.count == 4 else { return nil }
    self.init(red: components[0], green: components[1], blue: components[2], alpha: components[3])
  }

  var wireComponents: [Double] {
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
    guard getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
      return [0, 0, 0, Double(cgColor.alpha)]
    }
    return [red, green, blue, alpha].map(Double.init)
  }
}

extension MenuAnchor {
  var sourceRect: CGRect {
    switch self {
    case .point(let point): return CGRect(x: point.x, y: point.y, width: 1, height: 1)
    case .rect(let rect): return rect
    }
  }
}
