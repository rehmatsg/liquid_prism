import QuartzCore
import UIKit

@MainActor
final class GlassDisplayObserver {
  var onChange: ((Double) -> Void)?
  private weak var view: UIView?
  private let edrRestore = EDRRestore()
  private var enabled = true
  private var sentinel: SentinelView?
  private let notifications = NotificationTokens()
  private var headroomObservation: NSKeyValueObservation?
  private weak var screen: UIScreen?
  private var lastHeadroom: Double?
  private var generation = 0

  static func supports(_ layer: CAMetalLayer) -> Bool {
    layer.pixelFormat == .bgra10_xr && layer.colorspace?.name == CGColorSpace.extendedSRGB
  }

  func attach(to view: UIView, enabled: Bool) {
    self.enabled = enabled
    if self.view === view { refresh(); return }
    detach()
    self.view = view
    sentinel = SentinelView.install(in: view) { [weak self] in self?.refresh() }
    for name in [UIScreen.brightnessDidChangeNotification,
                 UIApplication.didBecomeActiveNotification,
                 UIApplication.didEnterBackgroundNotification,
                 NSNotification.Name.NSProcessInfoPowerStateDidChange] {
      notifications.tokens.append(NotificationCenter.default.addObserver(
        forName: name, object: nil, queue: .main
      ) { [weak self] _ in
        MainActor.assumeIsolated { self?.refresh() }
      })
    }
    refresh()
    let token = generation
    for delay in [0.25, 0.75, 1.5, 3.0] {
      DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
        guard let self, self.generation == token else { return }
        self.refresh()
      }
    }
  }

  func detach() {
    generation += 1
    edrRestore.restore()
    screen = nil
    headroomObservation = nil
    notifications.removeAll()
    sentinel?.uninstall()
    sentinel = nil
    view = nil
    lastHeadroom = nil
  }

  func refresh() {
    guard #available(iOS 16.0, *), let view,
          let target = view.layer as? CAMetalLayer else {
      publish(1)
      return
    }
    edrRestore.track(target)
    let supported = Self.supports(target)
    let allowed = UIApplication.shared.applicationState != .background
    let requested = edrRestore.initialEDR || (enabled && supported && allowed)
    if target.wantsExtendedDynamicRangeContent != requested {
      target.wantsExtendedDynamicRangeContent = requested
    }
    let currentScreen = view.window?.screen
    if screen !== currentScreen {
      headroomObservation = nil
      screen = currentScreen
      headroomObservation = currentScreen?.observe(\.currentEDRHeadroom, options: [.new]) {
        [weak self] _, _ in
        DispatchQueue.main.async { [weak self] in self?.refresh() }
      }
    }
    publish(enabled && supported && allowed ? Double(currentScreen?.currentEDRHeadroom ?? 1) : 1)
  }

  private func publish(_ value: Double) {
    let headroom = value.isFinite ? min(max(value, 1), 1.3) : 1
    guard headroom != lastHeadroom else { return }
    lastHeadroom = headroom
    onChange?(headroom)
  }
}

private final class EDRRestore {
  private weak var layer: CAMetalLayer?
  private(set) var initialEDR = false

  func track(_ target: CAMetalLayer) {
    guard layer !== target else { return }
    restore()
    layer = target
    if #available(iOS 16.0, *) {
      initialEDR = target.wantsExtendedDynamicRangeContent
    }
  }

  func restore() {
    if #available(iOS 16.0, *), let layer {
      layer.wantsExtendedDynamicRangeContent = initialEDR
    }
    layer = nil
    initialEDR = false
  }

  deinit {
    restore()
  }
}
