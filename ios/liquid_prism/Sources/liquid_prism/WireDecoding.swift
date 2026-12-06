import CoreGraphics
import Foundation

extension Dictionary where Key == String, Value == Any {
  func int(_ key: String) -> Int? {
    if let n = self[key] as? NSNumber { return n.intValue }
    return self[key] as? Int
  }

  func double(_ key: String) -> Double? {
    if let n = self[key] as? NSNumber { return n.doubleValue }
    return self[key] as? Double
  }

  func cgFloat(_ key: String) -> CGFloat? {
    double(key).map { CGFloat($0) }
  }

  func bool(_ key: String, default defaultValue: Bool) -> Bool {
    if let n = self[key] as? NSNumber { return n.boolValue }
    return self[key] as? Bool ?? defaultValue
  }

  func string(_ key: String) -> String? { self[key] as? String }

  func enumValue<E: RawRepresentable>(_ key: String, default defaultValue: E) -> E
  where E.RawValue == String {
    (self[key] as? String).flatMap(E.init(rawValue:)) ?? defaultValue
  }

  func enumValue<E: RawRepresentable>(_ key: String) -> E?
  where E.RawValue == String {
    (self[key] as? String).flatMap(E.init(rawValue:))
  }
}

extension MenuAnchor {
  init?(wire value: Any?) {
    guard let map = value as? [String: Any],
          let type = map["type"] as? String else { return nil }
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
