import SwiftUI
import UIKit

/// Follows how the device is held, measures any position that is missing something, and picks what to ask for next.
@MainActor @Observable final class Director {
  static let shared = Director()

  enum Mode: Equatable {
    case starting
    case settling(hint: String?)
    case measuring(Position)
    case move(to: Position, for: HandTask?)
    case hand(HandTask, step: Int)
    case finished
  }

  private(set) var mode = Mode.starting
  private(set) var current: Position?
  private(set) var progress = ProgressStore.load()
  private(set) var secondsPerScene = 3.0
  private(set) var isDuo = false
  var justFinished: String?

  @ObservationIgnored private var hinge: (status: String, angle: Double)?
  @ObservationIgnored private var keyboard = CGRect.zero
  @ObservationIgnored private var started = false
  @ObservationIgnored private var falseAlarms: [String: Int] = [:]
  private static let allowedFalseAlarms = 2
  @ObservationIgnored private var guide: GuideWindow?
  @ObservationIgnored private let frames = FrameRecorder()
  @ObservationIgnored private let stage = Stage.shared
  @ObservationIgnored private var only: Position? = {
    let arguments = ProcessInfo.processInfo.arguments
    guard let index = arguments.firstIndex(of: "--only"), index + 1 < arguments.count else { return nil }
    return Position(rawValue: arguments[index + 1])
  }()

  // MARK: What is left

  var positions: [Position] { only.map { [$0] } ?? (isDuo ? Position.duo : Position.phone) }
  var tasks: [HandTask] { isDuo ? HandTask.order : [] }

  func isOpen(_ position: Position) -> Bool { !progress.complete(position) && !progress.skippedPositions.contains(position) }
  func isOpen(_ task: HandTask) -> Bool { !progress.tasks.contains(task) && !progress.skippedTasks.contains(task) }

  private var nextPosition: Position? { positions.first { !$0.optional && isOpen($0) } }
  private var nextTask: HandTask? { tasks.first(where: isOpen) }
  private var nextOptional: Position? { positions.first { $0.optional && isOpen($0) } }

  var stepCount: Int { positions.count + tasks.count }
  var stepsDone: Int { positions.filter { !isOpen($0) }.count + tasks.filter { !isOpen($0) }.count }
  var fraction: Double {
    let total = positions.reduce(0) { $0 + ProgressStore.all(for: $1).count } + tasks.count
    let done = positions.reduce(0) { $0 + progress.doneCount($1) } + progress.tasks.count
    return total == 0 ? 0 : Double(done) / Double(total)
  }
  func timeLeft(_ position: Position) -> String {
    let seconds = Double(progress.remaining(position).count) * secondsPerScene
    return seconds < 50 ? "under a minute left" : "about \(max(1, Int((seconds / 60).rounded()))) min left"
  }

  func skip() {
    switch mode {
    case .move(let position, nil): progress.skippedPositions.insert(position)
    case .move(_, let task?), .hand(let task, _): progress.skippedTasks.insert(task)
    default: return
    }
    progress.save()
  }

  func redo(_ position: Position) {
    progress.scenes[position.rawValue] = nil
    progress.skippedPositions.remove(position)
    progress.save()
  }

  func redo(_ task: HandTask) {
    progress.tasks.remove(task)
    progress.skippedTasks.remove(task)
    progress.save()
  }

  // MARK: Reading the device

  func start() {
    guard !started else { return }
    started = true
    preview(ProcessInfo.processInfo.arguments)
    UIApplication.shared.isIdleTimerDisabled = true
    for name in [UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardDidHideNotification] {
      NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { note in
        let hidden = note.name == UIResponder.keyboardDidHideNotification
        let end = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect) ?? .zero
        MainActor.assumeIsolated { Director.shared.keyboard = hidden ? .zero : end }
      }
    }
    Task { await run() }
  }

  /// `--assume-done <positions and tasks>` and `--progress` show later screens without measuring first.
  private func preview(_ arguments: [String]) {
    if let index = arguments.firstIndex(of: "--assume-done"), index + 1 < arguments.count {
      for name in arguments[index + 1].split(separator: ",").map(String.init) {
        if let position = Position(rawValue: name) { progress.scenes[name] = Set(ProgressStore.all(for: position).map(\.name)) }
        if name.hasSuffix(":main") { progress.scenes[String(name.dropLast(5))] = Set(ProbeScene.main.map(\.name)) }
        if let task = HandTask(rawValue: name) { progress.tasks.insert(task) }
      }
    }
    if arguments.contains("--progress") { GuideView.showsProgress.value = true }
  }

  private func posture() -> Posture? {
    guard let window = Capture.window else { return nil }
    var edge = "none"
    if #available(iOS 27.1, *) {
      switch window.traitCollection.verticalBarEdge {
      case .leading: edge = window.traitCollection.layoutDirection == .rightToLeft ? "trailing" : "leading"
      case .trailing: edge = window.traitCollection.layoutDirection == .rightToLeft ? "leading" : "trailing"
      default: break
      }
    }
    let orientation =
      switch window.windowScene?.effectiveGeometry.interfaceOrientation {
      case .portrait: "portrait"
      case .portraitUpsideDown: "portraitUpsideDown"
      case .landscapeLeft: "landscapeLeft"
      case .landscapeRight: "landscapeRight"
      default: "unknown"
      }
    return Posture(
      window: window.bounds.size, orientation: orientation, edge: edge, hinge: hinge?.status ?? "noHinge",
      angle: hinge?.angle ?? -1)
  }

  private func position(_ posture: Posture) -> Position? {
    posture.position(on: Capture.window?.screen.bounds.size ?? posture.window)
  }

  private func describe(_ posture: Posture) -> [String: Any] {
    guard let window = Capture.window else { return [:] }
    var regions: [[String: Any]] = []
    if #available(iOS 27.1, *) {
      for (kind, name) in [(UIView.ReservedRegion.Kind.occlusion, "occlusion"), (.division, "division")] {
        for region in window.reservedRegions(kind: kind, options: .includeInactive) {
          regions.append(["kind": name, "frame": Capture.rect(region.frame), "active": region.isActive])
        }
      }
    }
    let safe = window.safeAreaInsets, traits = window.traitCollection
    return [
      "posture": posture.key, "window": [posture.window.width, posture.window.height], "orientation": posture.orientation,
      "edge": posture.edge, "hinge": posture.hinge, "angle": posture.angle, "scale": window.screen.scale,
      "safeArea": ["top": safe.top, "left": safe.left, "bottom": safe.bottom, "right": safe.right],
      "sizeClass": [traits.horizontalSizeClass.rawValue, traits.verticalSizeClass.rawValue],
      "textSize": traits.preferredContentSizeCategory.rawValue, "regions": regions, "os": UIDevice.current.systemVersion,
      "device": ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? UIDevice.current.model,
    ]
  }

  private func watchHinge(_ window: UIWindow) {
    guard #available(iOS 27.1, *) else { return }
    window.addInteraction(
      UIHingeInteraction { [weak self] _, update in
        guard let self else { return }
        guard let hinge = update.hinge else { self.hinge = nil; return }
        let status =
          switch hinge.status {
          case .closed: "closed"
          case .partiallyOpen: "partiallyOpen"
          case .fullyOpen: "fullyOpen"
          default: "unknown"
          }
        self.hinge = (status, (Double(hinge.angle) * 180 / .pi).rounded())
        self.isDuo = true
      })
  }

  private var active: Bool { UIApplication.shared.applicationState == .active }
  private func pause(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

  // MARK: The loop

  private func run() async {
    await pause(0.8)
    guard let window = Capture.window, let scene = window.windowScene else { return }
    let guide = GuideWindow(windowScene: scene)
    self.guide = guide
    guide.isHidden = false
    watchHinge(window)
    await pause(0.7)
    if only == .phoneSideways {
      scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))
      await pause(1.5)
    }
    while true {
      guard let posture = await steady() else { continue }
      let position = position(posture)
      current = position
      if let position, isOpen(position), positions.contains(position) {
        await measure(position, posture)
      } else if let next = nextPosition {
        await ask(for: next, task: nil)
      } else if let task = nextTask {
        if position == task.start { await perform(task) } else { await ask(for: task.start, task: task) }
      } else if let next = nextOptional {
        await ask(for: next, task: nil)
      } else {
        if mode != .finished {
          mode = .finished
          try? Data().write(to: ProgressStore.folder.appendingPathComponent("finished"))
        }
        await pause(0.3)
      }
    }
  }

  /// The posture once it holds still, or nil while the app is in the background.
  private func steady() async -> Posture? {
    guard active, var last = posture() else { await pause(0.3); return nil }
    if let current, position(last) == current { return last }
    var still = 0.0
    while still < 1 {
      await pause(0.1)
      guard active, let next = posture() else { return nil }
      let calm = next.matches(last) && abs(next.angle - last.angle) < 4
      let halfway = next.hinge != "partiallyOpen" || (40...160).contains(next.angle)
      still = calm && halfway ? still + 0.1 : 0
      last = next
      if !halfway {
        mode = .settling(hint: next.angle > 160 ? "Nearly flat. Open it all the way, or bend it halfway." : "Nearly shut. Close it, or open it halfway.")
      } else if mode != .settling(hint: nil) {
        mode = .settling(hint: nil)
      }
    }
    return last
  }

  private func ask(for position: Position, task: HandTask?) async {
    let wanted = Mode.move(to: position, for: task)
    if mode != wanted {
      stage.show(ProbeScene(name: "blank"))
      mode = wanted
    }
    await pause(0.15)
  }

  // MARK: Automatic measuring

  private func settle(_ window: UIWindow, atLeast: Double = 0.35) async {
    await pause(atLeast)
    var last = Capture.signature(window), still = 0.0, waited = 0.0
    while still < 0.25, waited < 3 {
      await pause(0.08)
      waited += 0.08
      let next = Capture.signature(window)
      still = next == last ? still + 0.08 : 0
      last = next
    }
  }

  private func apply(_ scene: ProbeScene, to window: UIWindow) {
    if let size = scene.textSize { window.traitOverrides.preferredContentSizeCategory = size } else { window.traitOverrides.remove(UITraitPreferredContentSizeCategory.self) }
    if scene.rightToLeft { window.traitOverrides.layoutDirection = .rightToLeft } else { window.traitOverrides.remove(UITraitLayoutDirection.self) }
    if scene.boldText { window.traitOverrides.legibilityWeight = .bold } else { window.traitOverrides.remove(UITraitLegibilityWeight.self) }
  }

  private func measure(_ position: Position, _ held: Posture) async {
    guard let window = Capture.window else { return }
    mode = .measuring(position)
    let log = Log("position-" + position.rawValue)
    log.write("posture", describe(held))
    let ok = { self.active && self.posture()?.matches(held) == true }
    for scene in progress.remaining(position) {
      let began = Date()
      apply(scene, to: window)
      let complete = await capture(scene, window, log, position, ok)
      frames.stop()
      window.endEditing(true)
      if !complete, await stillHeld(held) {
        falseAlarms[scene.name, default: 0] += 1
        if falseAlarms[scene.name]! > Self.allowedFalseAlarms {
          log.write("unstable", ["scene": scene.name])
          log.flush()
          progress.scenes[position.rawValue, default: []].insert(scene.name)
          progress.save()
          continue
        }
      }
      guard complete else {
        log.write("moved", ["scene": scene.name])
        log.flush()
        apply(ProbeScene(name: "blank"), to: window)
        stage.show(ProbeScene(name: "blank"))
        current = nil
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        return
      }
      log.write("scene-done", ["scene": scene.name])
      log.flush()
      secondsPerScene = secondsPerScene * 0.9 + Date().timeIntervalSince(began) * 0.1
      progress.scenes[position.rawValue, default: []].insert(scene.name)
      progress.save()
    }
    apply(ProbeScene(name: "blank"), to: window)
    celebrate(position.name)
  }

  /// Whether the device is in fact where it was, so the scene and not the hand upset the reading.
  private func stillHeld(_ held: Posture) async -> Bool {
    guard let window = Capture.window else { return false }
    apply(ProbeScene(name: "blank"), to: window)
    await pause(0.5)
    return active && posture()?.matches(held) == true
  }

  private func celebrate(_ name: String) {
    justFinished = name
    UINotificationFeedbackGenerator().notificationOccurred(.success)
    Task { await pause(4); if justFinished == name { justFinished = nil } }
  }

  /// Shows a scene and records each of its steps; false once the device moves.
  private func capture(_ scene: ProbeScene, _ window: UIWindow, _ log: Log, _ position: Position, _ ok: () -> Bool) async -> Bool {
    func snapshot(_ step: String, via: String = "") -> Bool {
      guard ok() else { return false }
      log.write(
        "snapshot",
        [
          "scene": scene.name, "step": step, "via": via, "selection": stage.state.selection, "presented": stage.state.presented,
          "keyboard": keyboard == .zero ? [] : Capture.rect(keyboard), "scroll": Capture.scroll(window),
          "elements": Capture.elements(window),
        ])
      return true
    }
    if scene.counted != nil {
      for count in scene.counts {
        stage.show(scene.with(count))
        await settle(window)
        guard snapshot("count-\(count)") else { return false }
      }
      return true
    }
    stage.show(scene)
    await settle(window, atLeast: 0.5)
    guard snapshot("rest") else { return false }

    if scene.scrolls, let scroll = Capture.contentScroll(window) {
      let top = -scroll.adjustedContentInset.top
      for distance in [-60, 10, 25, 40, 60, 120] {
        scroll.setContentOffset(CGPoint(x: 0, y: top + CGFloat(distance)), animated: false)
        await settle(window, atLeast: 0.25)
        guard snapshot("scroll\(distance)") else { return false }
      }
      scroll.setContentOffset(CGPoint(x: 0, y: top), animated: false)
      await settle(window, atLeast: 0.25)
    }
    guard scene.search != .none else { return true }

    let motion = Log("motion-" + position.rawValue)
    frames.context = { ["scene": scene.name, "selection": self.stage.state.selection, "keyboard": Capture.rect(self.keyboard)] }
    var via = "tap"
    if scene.search == .tabField || scene.search == .tabPlain {
      if scene.name == "tab-search" { frames.start(motion) }
      motion.write("open", ["scene": scene.name])
      if !Capture.press(window, symbol: "magnifyingglass") { via = "missing" }
      await pause(0.3)
      if stage.state.selection != Stage.searchTab { stage.state.selection = Stage.searchTab; via += "+selection" }
      await settle(window, atLeast: 0.9)
      guard snapshot("search", via: via) else { return false }
    }
    if scene.search != .tabField {
      if let field = Capture.editor(window) { field.becomeFirstResponder(); via = "field" } else { stage.state.presented = true; via = "binding" }
      await settle(window, atLeast: 0.9)
      guard snapshot("focused", via: via) else { return false }
    }
    window.endEditing(true)
    await settle(window, atLeast: 0.7)
    guard snapshot("keyboard-down") else { return false }
    motion.write("close", ["scene": scene.name])
    via = Capture.press(window, symbol: "xmark") ? "tap" : "binding"
    if via == "binding" { stage.state.presented = false }
    await settle(window, atLeast: 0.9)
    frames.stop()
    motion.flush()
    return snapshot("closed", via: via)
  }

  // MARK: Jobs done by hand

  private func perform(_ task: HandTask) async {
    guard let window = Capture.window else { return }
    stage.show(task.scene)
    mode = .hand(task, step: 0)
    let log = Log("hand-" + task.rawValue)
    log.write("begin", posture().map(describe) ?? [:])
    frames.context = { ["position": self.posture()?.key ?? "", "selection": self.stage.state.selection, "keyboard": Capture.rect(self.keyboard)] }
    await settle(window, atLeast: 0.6)
    frames.start(log)
    var step = 0
    while isOpen(task), step < task.steps.count {
      await pause(0.05)
      guard active else { continue }
      if let posture = posture() { current = position(posture) }
      if advanced(task, step, window) {
        step += 1
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if step < task.steps.count { mode = .hand(task, step: step) }
      }
    }
    await settle(window, atLeast: 0.9)
    frames.stop()
    log.write(step == task.steps.count ? "done" : "skipped", [:])
    log.flush()
    if step == task.steps.count {
      progress.tasks.insert(task)
      progress.save()
      celebrate(task.name)
    }
    window.endEditing(true)
    current = nil
  }

  private func advanced(_ task: HandTask, _ step: Int, _ window: UIWindow) -> Bool {
    var pulled = 0.0
    if let scroll = Capture.contentScroll(window) { pulled = scroll.contentOffset.y + scroll.adjustedContentInset.top }
    switch (task, step) {
    case (.shrinkBar, 0):
      return pulled > 40 && Capture.elements(window, brief: true).contains {
        let f = $0["f"] as! [Double]
        return ($0["c"] as! String).hasSuffix("_UITabBarPlatterView") && f[2] < 60 && f[2] > 30
      }
    case (.shrinkBar, 1), (.largeTitle, 1): return pulled < 1
    case (.largeTitle, 0): return pulled > 90
    case (.largeTitle, 2): return pulled < -40
    case (_, 0): return stage.state.selection == Stage.searchTab
    case (.turnSearching, 1): return current == .openSideways
    case (.foldSearching, 1): return current?.fold == .folded
    case (.unfoldSearching, 1): return current?.fold == .open
    default: return stage.state.selection != Stage.searchTab
    }
  }
}
