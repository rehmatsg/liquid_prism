import UIKit

final class Recorder: NSObject {
  static let shared = Recorder()
  var phase = ""
  private var link: CADisplayLink?
  private var began = 0.0
  private var lines: [String] = []

  func start() {
    began = CACurrentMediaTime()
    link = CADisplayLink(target: self, selector: #selector(tick))
    link?.add(to: .main, forMode: .common)
  }

  func stop() {
    link?.invalidate()
    let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    try? lines.joined(separator: "\n").write(
      to: url.appendingPathComponent("frames.jsonl"), atomically: true, encoding: .utf8)
  }

  private func walk(_ view: UIView, _ depth: Int, _ visit: (UIView, Int) -> Void) {
    visit(view, depth)
    view.subviews.forEach { walk($0, depth + 1, visit) }
  }

  @objc private func tick() {
    var found: [[String: Any]] = []
    for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
      for window in scene.windows {
        walk(window, 0) { view, depth in
          let name = String(describing: type(of: view))
          guard
            ["Popover", "Arrow", "Tip", "Glass", "Platter", "Dimming"].contains(where: name.contains)
          else { return }
          let layer = view.layer.presentation() ?? view.layer
          let root = window.layer.presentation() ?? window.layer
          let frame = layer.convert(layer.bounds, to: root)
          let m = layer.transform
          found.append([
            "n": name, "d": depth, "a": (Double(layer.opacity) * 100).rounded() / 100,
            "f": [frame.minX, frame.minY, frame.width, frame.height].map { ($0 * 10).rounded() / 10 },
            "b": [layer.bounds.width, layer.bounds.height].map { ($0 * 10).rounded() / 10 },
            "s": [(m.m11 * 1000).rounded() / 1000, (m.m22 * 1000).rounded() / 1000],
            "p": [layer.anchorPoint.x, layer.anchorPoint.y].map { ($0 * 1000).rounded() / 1000 },
            "r": Double(layer.cornerRadius),
          ])
        }
      }
    }
    let row: [String: Any] = [
      "t": ((CACurrentMediaTime() - began) * 1000).rounded() / 1000, "p": phase, "e": found,
    ]
    if let data = try? JSONSerialization.data(withJSONObject: row) {
      lines.append(String(decoding: data, as: UTF8.self))
    }
  }
}
