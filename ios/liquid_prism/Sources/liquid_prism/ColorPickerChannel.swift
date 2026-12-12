import Flutter
import UIKit

@MainActor
final class ColorPickerChannel: NSObject, @preconcurrency FlutterStreamHandler {
  private let overlayHost: MenuOverlayHost
  private var sink: FlutterEventSink?
  private lazy var presenter = ColorPickerPresenter()

  init(overlayHost: MenuOverlayHost = .shared) {
    self.overlayHost = overlayHost
  }

  func handle(_ call: FlutterMethodCall, result: FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "present":
      guard let request = ColorPickerRequest(wire: args) else {
        return result(FlutterError.invalidArguments("present: missing pickerId/color/anchor"))
      }
      let pickerId = request.pickerId
      guard let host = overlayHost.installedHostView() else {
        return result(["accepted": false, "pickerId": pickerId, "reason": "no_window"])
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
        return result(FlutterError.invalidArguments("dismiss: missing pickerId"))
      }
      result(["dismissed": presenter.dismiss(pickerId: pickerId)])

    default:
      result(methodNotImplemented)
    }
  }

  func detach() {
    sink = nil
    presenter.dismiss()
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
