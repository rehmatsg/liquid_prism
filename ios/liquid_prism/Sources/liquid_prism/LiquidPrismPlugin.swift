import Flutter
import UIKit

/// Bridges Flutter method and event channels to native menus and system chrome.
public class LiquidPrismPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  private var methods: FlutterMethodChannel?

  private var _presenter: MenuPresenter?

  @MainActor
  private var presenter: MenuPresenter {
    if let _presenter { return _presenter }
    let created = MenuPresenter()
    _presenter = created
    return created
  }

  private var systemChrome: SystemChromeStreamHandler?
  private var display: GlassDisplayStreamHandler?
  private var colorPicker: ColorPickerChannel?

  private var currentMenuId: String?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let methods = FlutterMethodChannel(name: "liquid_prism/menus", binaryMessenger: registrar.messenger())
    let events = FlutterEventChannel(name: "liquid_prism/menus/events", binaryMessenger: registrar.messenger())
    let instance = LiquidPrismPlugin()
    instance.methods = methods
    registrar.addMethodCallDelegate(instance, channel: methods)
    events.setStreamHandler(instance)
    let chrome = SystemChromeStreamHandler(registrar: registrar)
    instance.systemChrome = chrome
    let display = GlassDisplayStreamHandler(registrar: registrar)
    instance.display = display
    FlutterEventChannel(name: "liquid_prism/display", binaryMessenger: registrar.messenger())
      .setStreamHandler(display)
    FlutterEventChannel(name: "liquid_prism/system_chrome", binaryMessenger: registrar.messenger())
      .setStreamHandler(chrome)
    FlutterMethodChannel(name: "liquid_prism/system", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { [weak chrome] call, result in
        MainActor.assumeIsolated {
          guard let chrome else { return result(FlutterMethodNotImplemented) }
          chrome.handle(call, result: result)
        }
      }
    let colorPicker = ColorPickerChannel()
    instance.colorPicker = colorPicker
    FlutterEventChannel(name: "liquid_prism/color_picker/events", binaryMessenger: registrar.messenger())
      .setStreamHandler(colorPicker)
    FlutterMethodChannel(name: "liquid_prism/color_picker", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { [weak colorPicker] call, result in
        MainActor.assumeIsolated {
          guard let colorPicker else { return result(FlutterMethodNotImplemented) }
          colorPicker.handle(call, result: result)
        }
      }
    MainActor.assumeIsolated {
      let host = MenuOverlayHost.shared
      host.preferredWindow = { [weak registrar] in registrar?.viewController?.view.window }
      host.onResize = { [weak instance] in instance?.presenter.dismiss() }
      host.ensureInstalled()
    }
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    MainActor.assumeIsolated {
      route(call, result: result)
    }
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    MainActor.assumeIsolated {
      _presenter?.dismiss()
      eventSink = nil
      methods = nil
      systemChrome?.detach()
      systemChrome = nil
      display?.detach()
      display = nil
      colorPicker?.detach()
      colorPicker = nil
    }
  }

  @MainActor
  private func route(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]

    switch call.method {
    case "handshake":
      presenter.dismiss()
      currentMenuId = nil
      MenuOverlayHost.shared.ensureInstalled()
      result([
        "capabilities": ["nativeMenu": MenuPresenter.isSupported]
      ])

    case "show":
      MenuOverlayHost.shared.ensureInstalled()
      guard let menuId = args?.string("menuId"),
            let anchor = MenuAnchor(wire: args?["anchor"]),
            let menuMap = args?["menu"] as? [String: Any],
            let spec = MenuSpec(
              wire: menuMap,
              deferred: { [weak self] id in self?.makeDeferred(id, menuId: menuId) ?? MenuDeferred(id: id) { [] } }
            )
      else {
        result(FlutterError(code: "INVALID_ARGS", message: "show: missing menuId/anchor/menu", details: nil))
        return
      }
      guard let host = MenuOverlayHost.shared.hostView else {
        result(["accepted": false, "menuId": menuId, "reason": "no_window"])
        return
      }

      currentMenuId = menuId
      switch menuMap["appearance"] as? String {
      case "dark": host.overrideUserInterfaceStyle = .dark
      case "light": host.overrideUserInterfaceStyle = .light
      default: host.overrideUserInterfaceStyle = .unspecified
      }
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
          if event == .dismissed { self?.currentMenuId = nil }
        }
      )
      result(["accepted": accepted, "menuId": menuId])

    case "dismiss":
      let wasPresented = presenter.isPresented
      presenter.dismiss()
      result(["dismissed": wasPresented])

    case "debugSelect":
      let actionId = (call.arguments as? [String: Any])?["actionId"] as? String ?? ""
      presenter.debugSelect(actionId)
      result(nil)

    case "getPlatformVersion":
      result("iOS " + UIDevice.current.systemVersion)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func emit(_ map: [String: Any]) {
    eventSink?(map)
  }

  private func makeDeferred(_ id: String, menuId: String) -> MenuDeferred {
    MenuDeferred(id: id) { [methods] in
      guard let methods else { return [] }
      let reply = await withCheckedContinuation { (cont: CheckedContinuation<Any?, Never>) in
        methods.invokeMethod("resolveDeferred", arguments: ["menuId": menuId, "id": id]) { value in
          cont.resume(returning: value)
        }
      }
      guard let list = reply as? [Any] else { return [] }
      return list.compactMap {
        MenuElement.wire($0, deferred: { [weak self] id in
          self?.makeDeferred(id, menuId: menuId) ?? MenuDeferred(id: id) { [] }
        })
      }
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

final class GlassDisplayStreamHandler: NSObject, FlutterStreamHandler {
  private weak var registrar: (any FlutterPluginRegistrar)?
  private var sink: FlutterEventSink?
  private var observer: GlassDisplayObserver?
  private var generation = 0
  private var enabled = true

  init(registrar: any FlutterPluginRegistrar) { self.registrar = registrar }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    enabled = (arguments as? [String: Any])?["enabled"] as? Bool ?? true
    sink = events
    generation += 1
    let token = generation
    MainActor.assumeIsolated { attach(attempt: 0, token: token) }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    MainActor.assumeIsolated { detach() }
    return nil
  }

  @MainActor func detach() {
    generation += 1
    sink = nil
    observer?.detach()
    observer = nil
  }

  @MainActor private func attach(attempt: Int, token: Int) {
    guard sink != nil, token == generation else { return }
    guard let view = registrar?.viewController?.view else {
      if attempt < 50 {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
          self?.attach(attempt: attempt + 1, token: token)
        }
      } else { sink?(1.0) }
      return
    }
    let display = observer ?? GlassDisplayObserver()
    display.onChange = { [weak self] value in self?.sink?(value) }
    observer = display
    display.attach(to: view, enabled: enabled)
  }
}

final class SystemChromeStreamHandler: NSObject, FlutterStreamHandler {
  private weak var registrar: (any FlutterPluginRegistrar)?
  private var sink: FlutterEventSink?
  private var observer: SystemChromeObserver?
  private var generation = 0

  init(registrar: any FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    sink = events
    generation += 1
    let token = generation
    MainActor.assumeIsolated { attach(attempt: 0, token: token) }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    MainActor.assumeIsolated { detach() }
    return nil
  }

  @MainActor func detach() {
    generation += 1
    sink = nil
    observer?.detach()
    observer = nil
  }

  @MainActor
  func handle(_ call: FlutterMethodCall, result: FlutterResult) {
    switch call.method {
    case "setVerticalBarBehavior":
      guard #available(iOS 27.1, *),
        let controller = registrar?.viewController as? LiquidPrismViewController
      else {
        result(false)
        return
      }
      let args = call.arguments as? [String: Any]
      controller.verticalBarDisabled = (args?["behavior"] as? String) == "disabled"
      observer?.refresh()
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @MainActor
  private func attach(attempt: Int, token: Int) {
    guard sink != nil, token == generation else { return }
    guard let view = registrar?.viewController?.view else {
      if attempt < 50 {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
          MainActor.assumeIsolated { self?.attach(attempt: attempt + 1, token: token) }
        }
      }
      return
    }
    let observer = self.observer ?? SystemChromeObserver()
    observer.onChange = { [weak self, weak observer] chrome in
      var map = chrome.map
      map["hingeAngle"] = observer?.hingeAngle.map { $0 as Any } ?? NSNull()
      self?.sink?(map)
    }
    observer.onHingeAngle = { [weak self] angle in
      self?.sink?(["hingeAngle": angle.map { $0 as Any } ?? NSNull()])
    }
    observer.verticalBarDisabled = { [weak self] in
      (self?.registrar?.viewController as? LiquidPrismViewController)?.verticalBarDisabled ?? false
    }
    self.observer = observer
    observer.attach(to: view)
  }
}
