import SwiftUI
import UIKit

/// Finds posture changes, drives every scene once a posture settles, then records what the hand does.
/// Each record is one `PROBE {json}` line on stdout, also appended to `Documents/records.jsonl`.
@MainActor final class Recorder {
  static let shared = Recorder()
  private let model = ProbeModel.shared
  private var file: FileHandle?
  private var hinge: (status: String, angle: Double)?
  private var loggedAngle = -1000.0
  private var keyboard = CGRect.zero
  private var posture = ""
  private var captured: Set<String> = []
  private var started = false

  private let rotates = ProcessInfo.processInfo.arguments.contains("--rotate")

  func start() {
    guard !started else { return }
    started = true
    UIApplication.shared.isIdleTimerDisabled = true
    let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("records.jsonl")
    FileManager.default.createFile(atPath: url.path, contents: nil)
    file = try? FileHandle(forWritingTo: url)
    for name in [UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardDidHideNotification] {
      NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { note in
        let hidden = note.name == UIResponder.keyboardDidHideNotification
        let end = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect) ?? .zero
        MainActor.assumeIsolated { Recorder.shared.keyboard = hidden ? .zero : end }
      }
    }
    Task { await run() }
  }

  private var window: UIWindow? {
    UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
      .first { !$0.isHidden && NSStringFromClass(type(of: $0)).contains("UIWindow") || $0.isKeyWindow }
  }

  private func emit(_ kind: String, _ fields: [String: Any]) {
    var record = fields
    record["kind"] = kind
    record["time"] = (ProcessInfo.processInfo.systemUptime * 1000).rounded() / 1000
    guard let data = try? JSONSerialization.data(withJSONObject: record, options: [.sortedKeys]) else { return }
    print("PROBE " + String(decoding: data, as: UTF8.self))
    fflush(stdout)
    file?.write(data + Data([10]))
  }

  private func attachHinge(to window: UIWindow) {
    guard #available(iOS 27.1, *) else { return }
    window.addInteraction(
      UIHingeInteraction { [weak self] _, update in
        guard let self else { return }
        guard let hinge = update.hinge else { self.hinge = nil; return }
        let status: String
        switch hinge.status {
        case .closed: status = "closed"
        case .partiallyOpen: status = "partiallyOpen"
        case .fullyOpen: status = "fullyOpen"
        default: status = "unknown"
        }
        let angle = (Double(hinge.angle) * 180 / .pi).rounded()
        self.hinge = (status, angle)
        if abs(angle - self.loggedAngle) >= 15 {
          self.loggedAngle = angle
          self.emit("hinge", ["status": status, "angle": angle])
        }
      })
  }

  private func describePosture(_ window: UIWindow) -> (key: String, fields: [String: Any]) {
    let traits = window.traitCollection
    var edge = "none"
    var regions: [[String: Any]] = []
    if #available(iOS 27.1, *) {
      switch traits.verticalBarEdge {
      case .leading: edge = "leading"
      case .trailing: edge = "trailing"
      default: break
      }
      for (kind, name) in [(UIView.ReservedRegion.Kind.occlusion, "occlusion"), (.division, "division")] {
        for region in window.reservedRegions(kind: kind, options: .includeInactive) {
          regions.append(["kind": name, "frame": rect(region.frame), "active": region.isActive])
        }
      }
    }
    let orientation: String
    switch window.windowScene?.effectiveGeometry.interfaceOrientation {
    case .portrait: orientation = "portrait"
    case .portraitUpsideDown: orientation = "portraitUpsideDown"
    case .landscapeLeft: orientation = "landscapeLeft"
    case .landscapeRight: orientation = "landscapeRight"
    default: orientation = "unknown"
    }
    let size = window.bounds.size
    let safe = window.safeAreaInsets
    let fold = hinge?.status ?? "noHinge"
    let key = "\(Int(size.width))x\(Int(size.height)) \(orientation) rail:\(edge) hinge:\(fold)"
    return (
      key,
      [
        "posture": key, "window": [size.width, size.height], "orientation": orientation, "edge": edge,
        "hinge": fold, "angle": hinge?.angle ?? -1, "scale": window.screen.scale,
        "safeArea": ["top": safe.top, "left": safe.left, "bottom": safe.bottom, "right": safe.right],
        "sizeClass": [traits.horizontalSizeClass.rawValue, traits.verticalSizeClass.rawValue],
        "textSize": traits.preferredContentSizeCategory.rawValue, "regions": regions,
        "os": UIDevice.current.systemVersion,
        "device": ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? UIDevice.current.model,
      ]
    )
  }

  private func rect(_ r: CGRect) -> [Double] {
    [r.minX, r.minY, r.width, r.height].map { $0.isFinite ? (Double($0) * 100).rounded() / 100 : -1 }
  }

  private static let classes = [
    "TabBar", "TabButton", "LiquidLens", "Search", "TabAccessory", "NavigationBarPlatter", "PlatterView", "ButtonBarButton",
  ]

  private func visit(_ view: UIView, alpha: Float, _ body: (UIView, Float) -> Void) {
    guard !view.isHidden else { return }
    let shown = alpha * (view.layer.presentation()?.opacity ?? view.layer.opacity)
    body(view, shown)
    view.subviews.forEach { visit($0, alpha: shown, body) }
  }

  private func elements(_ window: UIWindow) -> [[String: Any]] {
    var rows: [[String: Any]] = []
    visit(window, alpha: 1) { view, alpha in
      let name = NSStringFromClass(type(of: view))
      let layer = view.layer.presentation() ?? view.layer
      let frame = self.rect(window.layer.convert(layer.bounds, from: layer))
      guard frame[2] > 0, frame[3] > 0 else { return }
      var row: [String: Any] = ["c": name, "f": frame, "a": (Double(alpha) * 100).rounded() / 100]
      if let image = (view as? UIImageView)?.image {
        let text = String(describing: image)
        guard let start = text.range(of: "symbol("), let end = text[start.upperBound...].firstIndex(of: ")") else { return }
        row["symbol"] = String(text[start.upperBound..<end])
      } else if let label = view as? UILabel {
        guard frame[1] > window.bounds.height / 2 || frame[0] > window.bounds.width - 90 || name.contains("Search") else { return }
        row["text"] = label.text ?? ""
        row["font"] = "\(label.font.fontName) \(label.font.pointSize)"
      } else if !Self.classes.contains(where: name.contains) {
        return
      }
      if let text = view.accessibilityLabel, !text.isEmpty { row["ax"] = text }
      if view.isFirstResponder { row["first"] = true }
      rows.append(row)
    }
    return rows
  }

  private func signature(_ window: UIWindow) -> String {
    let bars = elements(window).filter { ($0["a"] as? Double ?? 0) > 0.02 }.map { "\($0["c"]!)\($0["f"]!)\($0["a"]!)" }
    return "\(model.state.selection)\(model.state.presented)\(rect(keyboard))" + bars.joined()
  }

  private func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

  private func settle(_ window: UIWindow, atLeast: Double = 0.5) async {
    await pause(atLeast)
    var last = signature(window)
    var still = 0.0
    var waited = 0.0
    while still < 0.3, waited < 4 {
      await pause(0.1)
      waited += 0.1
      let next = signature(window)
      still = next == last ? still + 0.1 : 0
      last = next
    }
  }

  private func snapshot(_ window: UIWindow, scene: String, step: String, via: String = "", mode: String) {
    emit(
      "snapshot",
      [
        "mode": mode, "scene": scene, "step": step, "via": via, "posture": posture, "selection": model.state.selection,
        "presented": model.state.presented, "keyboard": keyboard == .zero ? [] : rect(keyboard),
        "elements": elements(window).filter { ($0["a"] as? Double ?? 0) > 0.02 },
      ])
  }

  /// Triggers the visible control showing `symbol`, preferring the bar's own buttons.
  private func press(_ window: UIWindow, symbol: String) -> Bool {
    var target: UIControl?
    visit(window, alpha: 1) { view, alpha in
      guard alpha > 0.5, let image = (view as? UIImageView)?.image,
        String(describing: image).contains("system: \(symbol))")
      else { return }
      var parent: UIView? = view
      while let next = parent, !(next is UIControl) || next is UITextField { parent = next.superview }
      if let control = parent as? UIControl { target = control }
    }
    guard let target else { return false }
    target.sendActions(for: .touchUpInside)
    if !(target.allControlEvents.contains(.touchUpInside)) { target.sendActions(for: .primaryActionTriggered) }
    return true
  }

  private func editor(_ window: UIWindow) -> UITextField? {
    var field: UITextField?
    visit(window, alpha: 1) { view, _ in if let text = view as? UITextField { field = field?.isFirstResponder == true ? field : text } }
    return field
  }

  /// Drives every scene; false when the posture changed underneath.
  private func tour(_ window: UIWindow, key: String) async -> Bool {
    func valid() -> Bool { describePosture(window).key == key }
    for (index, scene) in ProbeScene.all.enumerated() {
      model.headline = "Measuring \(index + 1) of \(ProbeScene.all.count): hold still"
      model.detail = key
      model.show(scene)
      await settle(window, atLeast: 0.6)
      guard valid() else { return false }
      snapshot(window, scene: scene.name, step: "rest", mode: "auto")

      var via = "field"
      if scene.toolbar {
        if let field = editor(window) { field.becomeFirstResponder() } else { model.state.presented = true; via = "binding" }
      } else {
        via = press(window, symbol: "magnifyingglass") ? "tap" : ""
        await pause(0.3)
        if model.state.selection != ProbeModel.searchTab {
          via += "+selection"
          model.state.selection = ProbeModel.searchTab
        }
      }
      await settle(window, atLeast: 0.9)
      guard valid() else { return false }
      snapshot(window, scene: scene.name, step: "search", via: via, mode: "auto")

      if let field = editor(window) {
        if !field.isFirstResponder {
          field.becomeFirstResponder()
          await settle(window)
          guard valid() else { return false }
          snapshot(window, scene: scene.name, step: "focused", mode: "auto")
        }
        if index == 0 {
          field.insertText("a")
          await settle(window)
          guard valid() else { return false }
          snapshot(window, scene: scene.name, step: "typed", mode: "auto")
        }
        field.resignFirstResponder()
        await settle(window)
        guard valid() else { return false }
        snapshot(window, scene: scene.name, step: "keyboard-down", mode: "auto")
        if index == 0, press(window, symbol: "xmark") {
          await settle(window, atLeast: 0.9)
          guard valid() else { return false }
          snapshot(window, scene: scene.name, step: "closed", mode: "auto")
        }
      }
    }
    return true
  }

  private func run() async {
    await pause(1)
    guard let first = window else { return }
    attachHinge(to: first)
    await pause(0.5)
    var turned = false
    while true {
      guard let window else { await pause(0.2); continue }
      var state = describePosture(window)
      if state.key != posture {
        posture = state.key
        emit("posture-changing", state.fields)
        model.headline = "Posture changed: hold still"
        model.detail = state.key
        var still = 0.0
        while still < 1.2 {
          await pause(0.1)
          let next = describePosture(window)
          still = next.key == posture ? still + 0.1 : 0
          posture = next.key
          state = next
        }
        emit("posture", state.fields)
      }
      let key = posture
      if captured.contains(key) || UIApplication.shared.applicationState != .active {
        await watch(window, key: key)
        continue
      }
      guard await tour(window, key: key) else { emit("interrupted", ["posture": key]); continue }
      captured.insert(key)
      model.done.append(key)
      emit("tour-done", ["posture": key])
      UINotificationFeedbackGenerator().notificationOccurred(.success)
      if rotates, !turned {
        turned = true
        window.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight)) { error in
          MainActor.assumeIsolated { Recorder.shared.emit("rotate-failed", ["error": error.localizedDescription]) }
        }
        await pause(1.5)
      } else if rotates {
        emit("finished", [:])
        return
      } else {
        model.show(ProbeScene.all[0])
      }
    }
  }

  /// Records every settled state the hand produces until the posture changes.
  private func watch(_ window: UIWindow, key: String) async {
    model.headline = "Done here. Now by hand:"
    model.detail =
      "1. Tap Search. 2. Type a letter. 3. Tap X. 4. Scroll down, then tap Search again, tap X.\nThen fold, unfold or rotate."
    var recorded = ""
    var last = ""
    var still = 0
    while describePosture(window).key == key {
      await pause(0.1)
      guard UIApplication.shared.applicationState == .active else { continue }
      let next = signature(window)
      still = next == last ? still + 1 : 0
      last = next
      if still == 4, next != recorded {
        recorded = next
        snapshot(window, scene: model.scene.name, step: "state", mode: "hand")
      }
    }
  }
}
