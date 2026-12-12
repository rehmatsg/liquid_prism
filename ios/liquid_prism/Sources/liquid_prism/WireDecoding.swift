import CoreGraphics
import Foundation
import UIKit

extension Dictionary where Key == String, Value == Any {
  func cgFloat(_ key: String) -> CGFloat? {
    (self[key] as? NSNumber).map { CGFloat($0.doubleValue) }
  }

  func bool(_ key: String, default defaultValue: Bool) -> Bool {
    (self[key] as? NSNumber)?.boolValue ?? defaultValue
  }

  func string(_ key: String) -> String? { self[key] as? String }

  func enumValue<E: RawRepresentable>(_ key: String, default defaultValue: E) -> E
  where E.RawValue == String {
    enumValue(key) ?? defaultValue
  }

  func enumValue<E: RawRepresentable>(_ key: String) -> E?
  where E.RawValue == String {
    string(key).flatMap(E.init(rawValue:))
  }
}

extension Optional {
  var orNull: Any { map { $0 as Any } ?? NSNull() }
}

extension MenuIcon {
  init?(imageBytes bytes: Data, wire map: [String: Any]) {
    let ratio = map.cgFloat("pixelRatio") ?? 1
    guard let image = UIImage(data: bytes, scale: ratio.isFinite ? max(ratio, 1) : 1)
    else { return nil }
    self = .image(image, templated: map.bool("templated", default: false))
  }
}

extension UIUserInterfaceStyle {
  init(wire value: Any?) {
    switch value as? String {
    case "dark": self = .dark
    case "light": self = .light
    default: self = .unspecified
    }
  }
}

extension MenuAnchor {
  init?(wire value: Any?) {
    guard let map = value as? [String: Any],
          let type = map.string("type") else { return nil }
    switch type {
    case "point":
      guard let x = map.cgFloat("x"), let y = map.cgFloat("y") else { return nil }
      self = .point(CGPoint(x: x, y: y))
    case "rect":
      guard let x = map.cgFloat("x"), let y = map.cgFloat("y"),
            let w = map.cgFloat("width"), let h = map.cgFloat("height") else { return nil }
      self = .rect(CGRect(x: x, y: y, width: w, height: h))
    default:
      return nil
    }
  }
}
