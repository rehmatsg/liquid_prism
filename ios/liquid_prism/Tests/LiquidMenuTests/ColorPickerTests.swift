import XCTest
@testable import liquid_prism

@MainActor
final class ColorPickerTests: XCTestCase {

  private func wire(_ overrides: [String: Any] = [:]) -> [String: Any] {
    var map: [String: Any] = [
      "pickerId": "lm_test-0001",
      "color": [0.0, 0.5, 1.0, 0.25],
      "supportsAlpha": false,
      "title": "Accent",
      "anchor": ["type": "rect", "x": 20.0, "y": 100.0, "width": 28.0, "height": 28.0],
      "appearance": "dark",
    ]
    for (key, value) in overrides { map[key] = value }
    return map
  }

  func testRequestDecodesTheWire() throws {
    let request = try XCTUnwrap(ColorPickerRequest(wire: wire()))
    XCTAssertEqual(request.pickerId, "lm_test-0001")
    XCTAssertEqual(request.color.wireComponents, [0, 0.5, 1, 0.25])
    XCTAssertFalse(request.supportsAlpha)
    XCTAssertEqual(request.title, "Accent")
    XCTAssertEqual(request.anchor.sourceRect, CGRect(x: 20, y: 100, width: 28, height: 28))
    XCTAssertEqual(request.appearance, .dark)

    let defaults = try XCTUnwrap(
      ColorPickerRequest(wire: wire(["supportsAlpha": NSNull(), "title": NSNull(), "appearance": NSNull()]))
    )
    XCTAssertTrue(defaults.supportsAlpha)
    XCTAssertNil(defaults.title)
    XCTAssertEqual(defaults.appearance, .unspecified)
  }

  func testRequestRejectsMissingFields() {
    XCTAssertNil(ColorPickerRequest(wire: nil))
    XCTAssertNil(ColorPickerRequest(wire: wire(["pickerId": NSNull()])))
    XCTAssertNil(ColorPickerRequest(wire: wire(["color": [1.0, 0.0, 0.0]])))
    XCTAssertNil(ColorPickerRequest(wire: wire(["color": [1.0, 0.0, "x", 1.0]])))
    XCTAssertNil(ColorPickerRequest(wire: wire(["anchor": ["type": "oval"]])))
  }

  func testWideGamutColorsLeaveTheSRGBRange() throws {
    let red = UIColor(displayP3Red: 1, green: 0, blue: 0, alpha: 1).wireComponents
    XCTAssertGreaterThan(red[0], 1)
    XCTAssertLessThan(red[1], 0)
    let decoded = try XCTUnwrap(UIColor(wire: red))
    for (a, b) in zip(decoded.wireComponents, red) {
      XCTAssertEqual(a, b, accuracy: 1e-6)
    }
  }

  func testPresentConfiguresTheSystemPicker() throws {
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }
    let presenter = ColorPickerPresenter()
    let request = try XCTUnwrap(ColorPickerRequest(wire: wire()))

    XCTAssertTrue(presenter.present(request, in: host, onChange: { _ in }, onFinish: { _ in }))
    let picker = try XCTUnwrap(presenter.picker)
    XCTAssertTrue(presenter.isPresented)
    XCTAssertEqual(presenter.currentId, "lm_test-0001")
    XCTAssertEqual(picker.selectedColor.wireComponents, [0, 0.5, 1, 0.25])
    XCTAssertFalse(picker.supportsAlpha)
    XCTAssertEqual(picker.title, "Accent")
    XCTAssertEqual(picker.overrideUserInterfaceStyle, .dark)
    XCTAssertTrue(picker.delegate === presenter)
    XCTAssertEqual(picker.modalPresentationStyle, .popover)
    XCTAssertTrue(picker.popoverPresentationController?.sourceView === host)
    XCTAssertEqual(
      picker.popoverPresentationController?.sourceRect,
      CGRect(x: 20, y: 100, width: 28, height: 28)
    )
    XCTAssertTrue(window.rootViewController?.presentedViewController === picker)

    presenter.dismiss()
  }

  func testPickerReportsChangesAndFinishesOnce() throws {
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }
    let presenter = ColorPickerPresenter()
    var changes: [[Double]] = []
    var finishes: [[Double]] = []
    presenter.present(
      try XCTUnwrap(ColorPickerRequest(wire: wire())),
      in: host,
      onChange: { changes.append($0.wireComponents) },
      onFinish: { finishes.append($0.wireComponents) }
    )
    let picker = try XCTUnwrap(presenter.picker)

    presenter.colorPickerViewController(picker, didSelect: .red, continuously: true)
    presenter.colorPickerViewController(UIColorPickerViewController(), didSelect: .green, continuously: false)
    XCTAssertEqual(changes, [UIColor.red.wireComponents])

    picker.selectedColor = .blue
    presenter.colorPickerViewControllerDidFinish(picker)
    presenter.colorPickerViewControllerDidFinish(picker)
    XCTAssertEqual(finishes, [UIColor.blue.wireComponents])
    XCTAssertFalse(presenter.isPresented)
    XCTAssertNil(presenter.picker)

    presenter.colorPickerViewController(picker, didSelect: .green, continuously: true)
    XCTAssertEqual(changes.count, 1)
    picker.dismiss(animated: false)
  }

  func testDismissMatchesThePickerId() throws {
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }
    let presenter = ColorPickerPresenter()
    var finishes = 0
    presenter.present(
      try XCTUnwrap(ColorPickerRequest(wire: wire())),
      in: host,
      onChange: { _ in },
      onFinish: { _ in finishes += 1 }
    )

    XCTAssertFalse(presenter.dismiss(pickerId: "lm_other-0002"))
    XCTAssertTrue(presenter.isPresented)
    XCTAssertEqual(finishes, 0)

    XCTAssertTrue(presenter.dismiss(pickerId: "lm_test-0001"))
    XCTAssertFalse(presenter.isPresented)
    XCTAssertEqual(finishes, 1)
    XCTAssertFalse(presenter.dismiss(pickerId: "lm_test-0001"))
    XCTAssertEqual(finishes, 1)
  }

  func testPresentingAgainFinishesThePreviousPicker() async throws {
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }
    let presenter = ColorPickerPresenter()
    var first: [[Double]] = []
    var secondFinished = false
    presenter.present(
      try XCTUnwrap(ColorPickerRequest(wire: wire())),
      in: host,
      onChange: { _ in },
      onFinish: { first.append($0.wireComponents) }
    )
    let firstPicker = try XCTUnwrap(presenter.picker)

    presenter.present(
      try XCTUnwrap(ColorPickerRequest(wire: wire(["pickerId": "lm_test-0002"]))),
      in: host,
      onChange: { _ in },
      onFinish: { _ in secondFinished = true }
    )
    XCTAssertEqual(first, [[0, 0.5, 1, 0.25]])
    XCTAssertEqual(presenter.currentId, "lm_test-0002")
    XCTAssertFalse(presenter.picker === firstPicker)

    presenter.colorPickerViewControllerDidFinish(firstPicker)
    XCTAssertEqual(first.count, 1)
    XCTAssertFalse(secondFinished)

    let second = try XCTUnwrap(presenter.picker)
    let deadline = Date().addingTimeInterval(5)
    while window.rootViewController?.presentedViewController !== second, Date() < deadline {
      try await Task.sleep(nanoseconds: 20_000_000)
    }
    XCTAssertTrue(window.rootViewController?.presentedViewController === second)
    presenter.dismiss()
    XCTAssertTrue(secondFinished)
  }

  func testPresentNeedsAWindow() throws {
    let presenter = ColorPickerPresenter()
    let accepted = presenter.present(
      try XCTUnwrap(ColorPickerRequest(wire: wire())),
      in: UIView(),
      onChange: { _ in },
      onFinish: { _ in }
    )
    XCTAssertFalse(accepted)
    XCTAssertFalse(presenter.isPresented)
  }

  func testPresentReturnsFalseWhenSynchronousPresentationFails() throws {
    final class RejectingViewController: UIViewController {
      override func present(
        _ viewControllerToPresent: UIViewController,
        animated flag: Bool,
        completion: (() -> Void)? = nil
      ) {}
    }

    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    let root = RejectingViewController()
    window.rootViewController = root
    let host = UIView(frame: window.bounds)
    root.view.addSubview(host)

    let presenter = ColorPickerPresenter()
    var finishes = 0
    let accepted = presenter.present(
      try XCTUnwrap(ColorPickerRequest(wire: wire())),
      in: host,
      onChange: { _ in },
      onFinish: { _ in finishes += 1 }
    )
    XCTAssertFalse(accepted)
    XCTAssertFalse(presenter.isPresented)
    XCTAssertNil(presenter.picker)
    XCTAssertNil(presenter.currentId)
    XCTAssertEqual(finishes, 0)
  }
}
