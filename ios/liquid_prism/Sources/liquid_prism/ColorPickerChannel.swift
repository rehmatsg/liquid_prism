import Flutter
import UIKit

final class ColorPickerChannel: NSObject, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var _presenter: ColorPickerPresenter?

  @MainActor
  private var presenter: ColorPickerPresenter {
    if let _presenter { return _presenter }
    let created = ColorPickerPresenter()
    _presenter = created
    return created
  }

  @MainActor
  func handle(_ call: FlutterMethodCall, result: FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "present":
      guard let request = ColorPickerRequest(wire: args) else {
        result(FlutterError(code: "INVALID_ARGS", message: "present: missing pickerId/color/anchor", details: nil))
        return
      }
      let pickerId = request.pickerId
      MenuOverlayHost.shared.ensureInstalled()
      guard let host = MenuOverlayHost.shared.hostView else {
        result(["accepted": false, "pickerId": pickerId, "reason": "no_window"])
        return
      }
      let accepted = presenter.present(
        request,
        in: host,
        onChange: { [weak self] color in self?.emit("changed", pickerId: pickerId, color: color) },
        onFinish: { [weak self] color in self?.emit("dismissed", pickerId: pickerId, color: color) }
      )
      result(["accepted": accepted, "pickerId": pickerId])

    case "dismiss":
      guard let pickerId = args?.string("pickerId") else {
        result(FlutterError(code: "INVALID_ARGS", message: "dismiss: missing pickerId", details: nil))
        return
      }
      result(["dismissed": presenter.dismiss(pickerId: pickerId)])

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @MainActor
  func detach() {
    _presenter?.dismiss()
    sink = nil
  }

  private func emit(_ event: String, pickerId: String, color: UIColor) {
    sink?(["event": event, "pickerId": pickerId, "color": color.wireComponents])
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }
}
