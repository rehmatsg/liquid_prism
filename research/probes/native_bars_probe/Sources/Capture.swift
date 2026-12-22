import SwiftUI
import UIKit

/// Reads the native bars of the measured window.
@MainActor enum Capture {
  private static let symbols = NSMapTable<UIImage, NSString>.weakToStrongObjects()

  static var window: UIWindow? {
    UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
      .first { !$0.isHidden && !($0 is GuideWindow) && $0.windowLevel == .normal }
  }

  static func rect(_ r: CGRect) -> [Double] {
    [r.minX, r.minY, r.width, r.height].map { $0.isFinite ? (Double($0) * 100).rounded() / 100 : -1 }
  }

  static func symbol(_ image: UIImage) -> String? {
    if let known = symbols.object(forKey: image) { return known.length == 0 ? nil : known as String }
    let text = String(describing: image)
    var name = ""
    if let start = text.range(of: "symbol("), let end = text[start.upperBound...].firstIndex(of: ")") {
      name = text[start.upperBound..<end].replacingOccurrences(of: "system: ", with: "")
    }
    symbols.setObject(name as NSString, forKey: image)
    return name.isEmpty ? nil : name
  }

  static func isContent(_ view: UIView) -> Bool {
    guard let scroll = view as? UIScrollView, !(scroll is UITextView) else { return false }
    return scroll.bounds.height > 200
  }

  static func visit(_ view: UIView, alpha: Float = 1, _ body: (UIView, Float) -> Bool) {
    guard !view.isHidden else { return }
    let shown = alpha * (view.layer.presentation()?.opacity ?? view.layer.opacity)
    guard shown > 0.02, body(view, shown) else { return }
    view.subviews.forEach { visit($0, alpha: shown, body) }
  }

  static func contentScroll(_ window: UIWindow) -> UIScrollView? {
    var found: UIScrollView?
    visit(window) { view, _ in
      if isContent(view), let scroll = view as? UIScrollView {
        found = scroll
        return false
      }
      return true
    }
    return found
  }

  static func elements(_ window: UIWindow, brief: Bool = false) -> [[String: Any]] {
    var rows: [[String: Any]] = []
    let full = window.bounds.size
    visit(window) { view, alpha in
      if isContent(view) { return false }
      let layer = view.layer.presentation() ?? view.layer
      let frame = rect(window.layer.convert(layer.bounds, from: layer))
      guard frame[2] > 0, frame[3] > 0, frame[2] < full.width - 0.5 || frame[3] < full.height - 0.5 else { return true }
      let name = NSStringFromClass(type(of: view))
      var row: [String: Any] = ["f": frame]
      if alpha < 0.995 { row["a"] = (Double(alpha) * 100).rounded() / 100 }
      if let image = (view as? UIImageView)?.image, let symbol = symbol(image) { row["symbol"] = symbol }
      if let label = view as? UILabel, let text = label.text, !text.isEmpty {
        row["text"] = text
        if !brief { row["font"] = "\(label.font.fontName) \(label.font.pointSize)" }
      }
      if view.isFirstResponder { row["first"] = true }
      let bar = ["Platter", "TabButton", "Search", "NavigationBar", "UITabBar", "Toolbar", "LiquidLens", "Accessory", "BarButton", "Title", "Badge"]
        .contains(where: name.contains)
      guard bar || row["symbol"] != nil || row["text"] != nil else { return true }
      row["c"] = String(name.suffix(48))
      rows.append(row)
      return true
    }
    return rows
  }

  static func scroll(_ window: UIWindow) -> [String: Any] {
    guard let scroll = contentScroll(window) else { return [:] }
    let inset = scroll.adjustedContentInset, safe = scroll.safeAreaInsets
    return [
      "offset": Double(scroll.contentOffset.y), "frame": rect(scroll.convert(scroll.bounds, to: window)),
      "inset": [inset.top, inset.left, inset.bottom, inset.right].map(Double.init),
      "safeArea": [safe.top, safe.left, safe.bottom, safe.right].map(Double.init),
    ]
  }

  static func editor(_ window: UIWindow) -> UITextField? {
    var field: UITextField?
    visit(window) { view, _ in
      if let text = view as? UITextField, field?.isFirstResponder != true { field = text }
      return !isContent(view)
    }
    return field
  }

  static func press(_ window: UIWindow, symbol wanted: String) -> Bool {
    var target: UIControl?
    visit(window) { view, alpha in
      if isContent(view) { return false }
      if alpha > 0.5, let image = (view as? UIImageView)?.image, symbol(image) == wanted {
        var parent: UIView? = view
        while let next = parent, !(next is UIControl) || next is UITextField { parent = next.superview }
        if let control = parent as? UIControl { target = control }
      }
      return true
    }
    target?.sendActions(for: .touchUpInside)
    return target != nil
  }

  static func signature(_ window: UIWindow) -> String {
    elements(window, brief: true).map { "\($0["f"]!)\($0["a"] ?? "")" }.joined()
  }
}

/// Appends JSON lines to one file in Documents.
@MainActor final class Log {
  private let handle: FileHandle?
  private var buffer = Data()

  init(_ name: String) {
    let url = ProgressStore.folder.appendingPathComponent(name + ".jsonl")
    if !FileManager.default.fileExists(atPath: url.path) { FileManager.default.createFile(atPath: url.path, contents: nil) }
    handle = try? FileHandle(forWritingTo: url)
    _ = try? handle?.seekToEnd()
  }

  func write(_ kind: String, _ fields: [String: Any]) {
    var record = fields
    record["kind"] = kind
    record["time"] = (Date().timeIntervalSince1970 * 1000).rounded() / 1000
    guard JSONSerialization.isValidJSONObject(record), let data = try? JSONSerialization.data(withJSONObject: record, options: .sortedKeys)
    else { return }
    buffer.append(data)
    buffer.append(10)
    if buffer.count > 200_000 { flush() }
  }

  func flush() {
    try? handle?.write(contentsOf: buffer)
    buffer.removeAll(keepingCapacity: true)
  }
}

/// Records the bars on every display frame while running.
@MainActor final class FrameRecorder: NSObject {
  private var link: CADisplayLink?
  private var log: Log?
  private var last = ""
  var context: () -> [String: Any] = { [:] }

  func start(_ log: Log) {
    stop()
    self.log = log
    last = ""
    let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
    link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
    link.add(to: .main, forMode: .common)
    self.link = link
  }

  func stop() {
    link?.invalidate()
    link = nil
    log?.flush()
    log = nil
  }

  @objc private func tick(_ link: CADisplayLink) {
    guard let window = Capture.window, let log else { return }
    let rows = Capture.elements(window, brief: true)
    let offset = Capture.contentScroll(window)?.contentOffset.y ?? 0
    let signature = "\(offset)\(window.bounds.size)" + rows.map { "\($0["f"]!)\($0["a"] ?? "")" }.joined()
    guard signature != last else { return }
    last = signature
    var record = context()
    record["frame"] = link.timestamp
    record["offset"] = Double(offset)
    record["window"] = [window.bounds.width, window.bounds.height]
    record["elements"] = rows
    log.write("frame", record)
  }
}
