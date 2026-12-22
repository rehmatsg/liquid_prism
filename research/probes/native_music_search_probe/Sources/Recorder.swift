import UIKit

/// Scrolls the page and opens search on a fixed timeline, logging the frames
/// on screen on every display refresh.
final class Recorder: NSObject {
  static let shared = Recorder()

  private var link: CADisplayLink?
  private var began = 0.0
  private var open: ((Bool) -> Void)?
  private var step = 0
  private var base: Double?
  private var lines: [String] = []

  func start(open: @escaping (Bool) -> Void) {
    guard link == nil else { return }
    self.open = open
    link = CADisplayLink(target: self, selector: #selector(tick))
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
      self.began = CACurrentMediaTime()
      self.link?.add(to: .main, forMode: .common)
    }
  }

  private var window: UIWindow? {
    UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first
  }

  private func walk(_ view: UIView, _ visit: (UIView) -> Void) {
    visit(view)
    view.subviews.forEach { walk($0, visit) }
  }

  private func ramp(_ time: Double, _ from: Double, _ to: Double) -> Double {
    min(max((time - from) / (to - from), 0), 1)
  }

  @objc private func tick() {
    guard let window else { return }
    let time = CACurrentMediaTime() - began
    var scroll: UIScrollView?
    walk(window) { view in
      if let view = view as? UIScrollView, view.contentSize.height > 1000, !view.isHidden,
        view.window != nil { scroll = view }
    }
    guard let scroll else { return }
    if base == nil {
      if time < 0.3 {
        scroll.contentOffset.y = -400
        return
      }
      base = -scroll.adjustedContentInset.top
      scroll.contentOffset.y = base!
    }
    let top = base!
    let phase: String
    switch time {
    case ..<1: phase = "rest"
    case ..<4:
      phase = "down"
      scroll.contentOffset.y = top + 180 * ramp(time, 1, 4)
    case ..<4.5: phase = "stuck"
    case ..<6:
      phase = "up"
      scroll.contentOffset.y = top + 180 * (1 - ramp(time, 4.5, 6))
    case ..<6.5: phase = "rest2"
    case ..<8.5:
      phase = "open"
      if step == 0 { step = 1; open?(true) }
    case ..<10:
      phase = "close"
      if step == 1 { step = 2; open?(false) }
    case ..<11:
      phase = "stuck2"
      if step == 2 { step = 3; scroll.contentOffset.y = top + 180 }
    case ..<13:
      phase = "openStuck"
      if step == 3 { step = 4; open?(true) }
    case ..<14.5:
      phase = "closeStuck"
      if step == 4 { step = 5; open?(false) }
    default:
      link?.invalidate()
      let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
      try? lines.joined(separator: "\n").write(
        to: url.appendingPathComponent("frames.jsonl"), atomically: true, encoding: .utf8)
      return
    }
    log(window, time: time, phase: phase, offset: scroll.contentOffset.y - top)
  }

  private func log(_ window: UIWindow, time: Double, phase: String, offset: Double) {
    var found: [[String: Any]] = []
    func add(_ view: UIView, _ name: String) {
      let layer = view.layer.presentation() ?? view.layer
      let root = window.layer.presentation() ?? window.layer
      let frame = layer.convert(layer.bounds, to: root)
      var alpha = 1.0
      var up: UIView? = view
      while let at = up { alpha *= Double((at.layer.presentation() ?? at.layer).opacity); up = at.superview }
      found.append([
        "n": name, "a": (alpha * 100).rounded() / 100, "h": view.isHidden,
        "f": [frame.minX, frame.minY, frame.width, frame.height].map { ($0 * 10).rounded() / 10 },
      ])
    }
    walk(window) { view in
      let name = String(describing: type(of: view))
      if view is UITextField {
        add(view, "field")
        walk(view) { inner in
          let kind = String(describing: type(of: inner))
          if inner !== view, inner.bounds.height > 30 { add(inner, "field>" + kind) }
        }
      } else if name.contains("LargeTitle") || name == "UINavigationBar" || name.contains("SearchBarBackground") {
        add(view, name)
      } else if let label = view as? UILabel, label.text == "Search" {
        add(view, "title \(Int(label.font.pointSize))")
      } else if name.contains("ButtonBarButton") || name.contains("Platter") {
        add(view, name)
      }
    }
    let row: [String: Any] = [
      "t": (time * 1000).rounded() / 1000, "p": phase, "o": (offset * 10).rounded() / 10, "e": found,
    ]
    if let data = try? JSONSerialization.data(withJSONObject: row) {
      lines.append(String(decoding: data, as: UTF8.self))
    }
  }
}
