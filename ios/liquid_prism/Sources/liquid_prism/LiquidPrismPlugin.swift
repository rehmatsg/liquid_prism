import Flutter
import UIKit

/// Bridges Flutter method and event channels to native menus and system chrome.
@MainActor
public class LiquidPrismPlugin: NSObject, @preconcurrency FlutterPlugin,
  @preconcurrency FlutterStreamHandler
{
  private var eventSink: FlutterEventSink?
  private var methods: FlutterMethodChannel?
  private var menuEvents: FlutterEventChannel?
  private var systemMethods: FlutterMethodChannel?
  private var systemChromeEvents: FlutterEventChannel?
  private var displayEvents: FlutterEventChannel?
  private var colorPickerMethods: FlutterMethodChannel?
  private var colorPickerEvents: FlutterEventChannel?
  private let overlayHost = MenuOverlayHost()
  private lazy var presenter = MenuPresenter()
  private var systemChrome: SystemChromeStreamHandler?
  private var display: GlassDisplayStreamHandler?
  private var colorPicker: ColorPickerChannel?
  private var nextDeferredToken = 0
  private var pendingDeferred: [Int: CheckedContinuation<Void, Never>] = [:]

  public static func register(with registrar: FlutterPluginRegistrar) {
    let messenger = registrar.messenger()
    let instance = LiquidPrismPlugin()

    let methods = FlutterMethodChannel(name: "liquid_prism/menus", binaryMessenger: messenger)
    instance.methods = methods
    registrar.addMethodCallDelegate(instance, channel: methods)
    let menuEvents = FlutterEventChannel(
      name: "liquid_prism/menus/events",
      binaryMessenger: messenger
    )
    instance.menuEvents = menuEvents
    menuEvents.setStreamHandler(instance)

    let chrome = SystemChromeStreamHandler(registrar: registrar)
    instance.systemChrome = chrome
    let systemChromeEvents = FlutterEventChannel(
      name: "liquid_prism/system_chrome",
      binaryMessenger: messenger
    )
    instance.systemChromeEvents = systemChromeEvents
    systemChromeEvents.setStreamHandler(chrome)
    let systemMethods = FlutterMethodChannel(
      name: "liquid_prism/system",
      binaryMessenger: messenger
    )
    instance.systemMethods = systemMethods
    systemMethods.setMethodCallHandler { [weak chrome] call, result in
      guard let chrome else { return result(methodNotImplemented) }
      chrome.handle(call, result: result)
    }

    let display = GlassDisplayStreamHandler(registrar: registrar)
    instance.display = display
    let displayEvents = FlutterEventChannel(
      name: "liquid_prism/display",
      binaryMessenger: messenger
    )
    instance.displayEvents = displayEvents
    displayEvents.setStreamHandler(display)

    let colorPicker = ColorPickerChannel(overlayHost: instance.overlayHost)
    instance.colorPicker = colorPicker
    let colorPickerEvents = FlutterEventChannel(
      name: "liquid_prism/color_picker/events",
      binaryMessenger: messenger
    )
    instance.colorPickerEvents = colorPickerEvents
    colorPickerEvents.setStreamHandler(colorPicker)
    let colorPickerMethods = FlutterMethodChannel(
      name: "liquid_prism/color_picker",
      binaryMessenger: messenger
    )
    instance.colorPickerMethods = colorPickerMethods
    colorPickerMethods.setMethodCallHandler { [weak colorPicker] call, result in
      guard let colorPicker else { return result(methodNotImplemented) }
      colorPicker.handle(call, result: result)
    }

    let host = instance.overlayHost
    host.preferredWindow = { [weak registrar] in registrar?.viewController?.view.window }
    host.onResize = { [weak instance] in instance?.presenter.dismiss() }
    host.ensureInstalled()
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    presenter.dismiss()
    cancelPendingDeferred()
    eventSink = nil
    methods?.setMethodCallHandler(nil)
    systemMethods?.setMethodCallHandler(nil)
    colorPickerMethods?.setMethodCallHandler(nil)
    menuEvents?.setStreamHandler(nil)
    systemChromeEvents?.setStreamHandler(nil)
    displayEvents?.setStreamHandler(nil)
    colorPickerEvents?.setStreamHandler(nil)
    methods = nil
    menuEvents = nil
    systemMethods = nil
    systemChromeEvents = nil
    displayEvents = nil
    colorPickerMethods = nil
    colorPickerEvents = nil
    systemChrome?.detach()
    systemChrome = nil
    display?.detach()
    display = nil
    colorPicker?.detach()
    colorPicker = nil
    overlayHost.detach()
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]

    switch call.method {
    case "handshake":
      presenter.dismiss()
      overlayHost.ensureInstalled()
      result([
        "capabilities": ["nativeMenu": MenuPresenter.isSupported]
      ])

    case "show":
      guard let menuId = args?.string("menuId"),
            let anchor = MenuAnchor(wire: args?["anchor"]),
            let menuMap = args?["menu"] as? [String: Any],
            let spec = MenuSpec(wire: menuMap, deferred: deferredFactory(menuId: menuId))
      else {
        return result(FlutterError.invalidArguments("show: missing menuId/anchor/menu"))
      }
      guard let host = overlayHost.installedHostView() else {
        return result(["accepted": false, "menuId": menuId, "reason": "no_window"])
      }
      host.overrideUserInterfaceStyle = UIUserInterfaceStyle(wire: menuMap["appearance"])
      let accepted = presenter.present(
        spec,
        at: anchor,
        in: host,
        onAction: { [weak self] actionId in
          self?.emit(["event": "action", "menuId": menuId, "actionId": actionId])
        },
        onLifecycle: { [weak self] event in
          self?.emit([
            "event": event == .presented ? "presented" : "dismissed",
            "menuId": menuId,
          ])
        }
      )
      result(["accepted": accepted, "menuId": menuId])

    case "dismiss":
      let wasPresented = presenter.isPresented
      presenter.dismiss()
      result(["dismissed": wasPresented])

    case "debugSelect":
      presenter.debugSelect(args?.string("actionId") ?? "")
      result(nil)

    case "getPlatformVersion":
      result(SystemChrome.platformVersion)

    default:
      result(methodNotImplemented)
    }
  }

  private func emit(_ map: [String: Any]) {
    eventSink?(map)
  }

  private func cancelPendingDeferred() {
    let pending = pendingDeferred
    pendingDeferred.removeAll()
    for continuation in pending.values {
      continuation.resume()
    }
  }

  private func deferredFactory(menuId: String) -> (String) -> MenuDeferred {
    { [weak self] id in self?.makeDeferred(id, menuId: menuId) ?? MenuDeferred(id: id) { [] } }
  }

  private func makeDeferred(_ id: String, menuId: String) -> MenuDeferred {
    let makeChild = deferredFactory(menuId: menuId)
    return MenuDeferred(id: id) { [weak self] in
      guard let self, let methods = self.methods else { return [] }
      let token = self.nextDeferredToken
      self.nextDeferredToken += 1
      var reply: Any?
      await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
        self.pendingDeferred[token] = cont
        methods.invokeMethod("resolveDeferred", arguments: ["menuId": menuId, "id": id]) {
          [weak self] value in
          guard let pending = self?.pendingDeferred.removeValue(forKey: token) else { return }
          reply = value
          pending.resume()
        }
      }
      guard let list = reply as? [Any] else { return [] }
      return list.compactMap { MenuElement.wire($0, deferred: makeChild) }
    }
  }

  public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }
}

@MainActor
final class FlutterViewLocator {
  private static let retryInterval: TimeInterval = 0.1
  private static let maxAttempts = 50

  private weak var registrar: (any FlutterPluginRegistrar)?
  private var generation = 0

  init(registrar: any FlutterPluginRegistrar) { self.registrar = registrar }

  var viewController: UIViewController? { registrar?.viewController }

  func locate(
    found: @escaping @MainActor (UIView) -> Void,
    missing: @escaping @MainActor () -> Void = {}
  ) {
    generation += 1
    poll(attempt: 0, token: generation, found: found, missing: missing)
  }

  func cancel() { generation += 1 }

  private func poll(
    attempt: Int,
    token: Int,
    found: @escaping @MainActor (UIView) -> Void,
    missing: @escaping @MainActor () -> Void
  ) {
    guard token == generation else { return }
    if let view = viewController?.view { return found(view) }
    guard attempt < Self.maxAttempts else { return missing() }
    DispatchQueue.main.asyncAfter(deadline: .now() + Self.retryInterval) { [weak self] in
      self?.poll(attempt: attempt + 1, token: token, found: found, missing: missing)
    }
  }
}

@MainActor
final class GlassDisplayStreamHandler: NSObject, @preconcurrency FlutterStreamHandler {
  private let locator: FlutterViewLocator
  private var sink: FlutterEventSink?
  private var observer: GlassDisplayObserver?
  private var enabled = true

  init(registrar: any FlutterPluginRegistrar) {
    locator = FlutterViewLocator(registrar: registrar)
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    enabled = (arguments as? [String: Any])?["enabled"] as? Bool ?? true
    sink = events
    locator.locate(
      found: { [weak self] view in self?.observe(view) },
      missing: { [weak self] in self?.sink?(1.0) }
    )
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    detach()
    return nil
  }

  func detach() {
    locator.cancel()
    sink = nil
    observer?.detach()
    observer = nil
  }

  private func observe(_ view: UIView) {
    let display = observer ?? GlassDisplayObserver()
    display.onChange = { [weak self] value in self?.sink?(value) }
    observer = display
    display.attach(to: view, enabled: enabled)
  }
}

@MainActor
final class SystemChromeStreamHandler: NSObject, @preconcurrency FlutterStreamHandler {
  private let locator: FlutterViewLocator
  private var sink: FlutterEventSink?
  private var observer: SystemChromeObserver?

  init(registrar: any FlutterPluginRegistrar) {
    locator = FlutterViewLocator(registrar: registrar)
  }

  private var controller: LiquidPrismViewController? {
    locator.viewController as? LiquidPrismViewController
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    locator.locate(found: { [weak self] view in self?.observe(view) })
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    detach()
    return nil
  }

  func detach() {
    locator.cancel()
    sink = nil
    observer?.detach()
    observer = nil
  }

  func handle(_ call: FlutterMethodCall, result: FlutterResult) {
    switch call.method {
    case "getPlatformVersion":
      result(SystemChrome.platformVersion)
    case "setVerticalBarBehavior":
      guard #available(iOS 27.1, *), let controller else { return result(false) }
      let args = call.arguments as? [String: Any]
      controller.verticalBarDisabled = args?.string("behavior") == "disabled"
      observer?.refresh()
      result(true)
    default:
      result(methodNotImplemented)
    }
  }

  private func observe(_ view: UIView) {
    let observer = self.observer ?? SystemChromeObserver()
    observer.onChange = { [weak self, weak observer] chrome in
      var map = chrome.map
      map["hingeAngle"] = (observer?.hingeAngle).orNull
      self?.sink?(map)
    }
    observer.onHingeAngle = { [weak self] angle in
      self?.sink?(["hingeAngle": angle.orNull])
    }
    observer.verticalBarDisabled = { [weak self] in
      self?.controller?.verticalBarDisabled ?? false
    }
    self.observer = observer
    observer.attach(to: view)
  }
}
