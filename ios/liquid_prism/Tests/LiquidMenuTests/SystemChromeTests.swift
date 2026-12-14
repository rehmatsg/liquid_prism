import XCTest
@testable import liquid_prism

final class SystemChromeTests: XCTestCase {
  func testEncodesEdgeRegionsAndMargins() {
    let chrome = SystemChrome(
      supported: true,
      verticalBarEdge: .right,
      occlusions: [.init(frame: CGRect(x: 867, y: 0, width: 84, height: 120))],
      divisions: [
        .init(
          frame: CGRect(x: 455.5, y: 0, width: 40, height: 669),
          margins: UIEdgeInsets(top: 0, left: 20, bottom: 0, right: 20),
          active: false)
      ])
    let map = chrome.map
    XCTAssertEqual(map["supported"] as? Bool, true)
    XCTAssertEqual(map["verticalBarEdge"] as? String, "right")
    XCTAssertTrue(map["horizontalSizeClass"] is NSNull)
    XCTAssertEqual(map["occlusions"] as? [[Double]], [[867, 0, 84, 120, 0, 0, 0, 0, 1]])
    XCTAssertEqual(map["divisions"] as? [[Double]], [[455.5, 0, 40, 669, 20, 0, 20, 0, 0]])
  }

  func testHorizontalBarsEncodeNoEdge() {
    let map = SystemChrome(
      supported: true, verticalBarEdge: nil, occlusions: [], divisions: []
    ).map
    XCTAssertTrue(map["verticalBarEdge"] is NSNull)
    XCTAssertEqual(SystemChrome.unsupported.map["supported"] as? Bool, false)
  }

  func testEncodesLeadingAndTrailingLayoutMargins() {
    var chrome = SystemChrome(
      supported: true, verticalBarEdge: .right, occlusions: [], divisions: [])
    XCTAssertTrue(chrome.map["layoutMargins"] is NSNull)
    chrome.layoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 0)
    XCTAssertEqual(chrome.map["layoutMargins"] as? [Double], [20, 0])
  }

  @MainActor
  func testReadsTheViewControllersMinimumLayoutMargins() {
    let controller = UIViewController()
    controller.view.frame = CGRect(x: 0, y: 0, width: 466, height: 678)
    let chrome = SystemChrome(view: controller.view)
    XCTAssertEqual(chrome.layoutMargins, controller.systemMinimumLayoutMargins)
    XCTAssertNil(SystemChrome(view: UIView()).layoutMargins)
  }

  func testEncodesDisplayCornerRadiusAndDefaultsToNull() {
    var chrome = SystemChrome(
      supported: false, verticalBarEdge: nil, occlusions: [], divisions: [])
    XCTAssertTrue(chrome.map["displayCornerRadius"] is NSNull)
    chrome.displayCornerRadius = SystemChrome.CornerRadii(
      topLeft: 55, topRight: 55, bottomLeft: 55, bottomRight: 55)
    XCTAssertEqual(chrome.map["displayCornerRadius"] as? [Double], [55, 55, 55, 55])
  }

  @MainActor
  func testDetachedViewReportsNoDisplayCornerRadius() {
    XCTAssertNil(SystemChrome.cornerRadii(in: UIView()))
  }

  @MainActor
  func testObserverReportsCornerRadiiWithoutSpuriousInitialZero() throws {
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }
    let observer = SystemChromeObserver()
    var reports: [SystemChrome.CornerRadii?] = []
    observer.onChange = { reports.append($0.displayCornerRadius) }
    observer.attach(to: host)
    window.layoutIfNeeded()
    XCTAssertFalse(reports.isEmpty)
    XCTAssertEqual(reports.first, reports.last)
    observer.detach()
  }

  func testEncodesHingeStateAndDefaultsToNone() {
    var chrome = SystemChrome(
      supported: true, verticalBarEdge: .right, occlusions: [], divisions: [])
    XCTAssertEqual(chrome.map["hasHinge"] as? Bool, false)
    XCTAssertTrue(chrome.map["posture"] is NSNull)
    chrome.hasHinge = true
    chrome.posture = .partiallyOpen
    XCTAssertEqual(chrome.map["hasHinge"] as? Bool, true)
    XCTAssertEqual(chrome.map["posture"] as? String, "partiallyOpen")
  }

  @MainActor
  func testObserverReportsHingeAngleAndPostureChanges() {
    let observer = SystemChromeObserver()
    var angles: [Double?] = []
    var postures: [SystemChrome.Posture?] = []
    observer.onHingeAngle = { angles.append($0) }
    observer.onChange = { postures.append($0.posture) }
    let view = UIView(frame: CGRect(x: 0, y: 0, width: 466, height: 678))
    observer.attach(to: view)
    postures.removeAll()
    observer.updateHinge(present: true, posture: .partiallyOpen, angle: 90)
    observer.updateHinge(present: true, posture: .partiallyOpen, angle: 120)
    observer.updateHinge(present: true, posture: .fullyOpen, angle: 180)
    observer.updateHinge(present: true, posture: .fullyOpen, angle: 180)
    XCTAssertEqual(angles, [90, 120, 180])
    XCTAssertEqual(postures, [.partiallyOpen, .fullyOpen])
    XCTAssertEqual(observer.current?.hasHinge, true)
    observer.detach()
    XCTAssertNil(observer.hingeAngle)
  }

  @MainActor
  func testDetachRemovesTheSentinelAndStopsReporting() {
    let observer = SystemChromeObserver()
    var reports = 0
    observer.onChange = { _ in reports += 1 }
    let view = UIView(frame: CGRect(x: 0, y: 0, width: 466, height: 678))
    observer.attach(to: view)
    XCTAssertEqual(view.subviews.filter { $0 is SentinelView }.count, 1)
    XCTAssertEqual(reports, 1)
    observer.detach()
    XCTAssertTrue(view.subviews.isEmpty)
    XCTAssertNil(observer.current)
    view.frame.size.width = 800
    view.layoutIfNeeded()
    observer.refresh()
    XCTAssertEqual(reports, 1)
    observer.attach(to: view)
    XCTAssertEqual(view.subviews.filter { $0 is SentinelView }.count, 1)
    XCTAssertEqual(reports, 2)
    observer.detach()
  }

  @MainActor
  func testReadsReduceTransparencyFromTheViewOnly() {
    XCTAssertFalse(SystemChrome.unsupported.reduceTransparency)
    XCTAssertEqual(
      SystemChrome(view: UIView()).reduceTransparency,
      UIAccessibility.isReduceTransparencyEnabled)
  }

  @MainActor
  func testPrivateLookupsAreCompiledOutWhenOptedOut() throws {
    #if LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS
    XCTAssertNil(DeviceGlass.tintAmount)
    XCTAssertNil(DeviceGlass.didChange)
    XCTAssertNil(SystemChrome.unsupported.glassTintAmount)
    XCTAssertTrue(SystemChrome.unsupported.map["glassTintAmount"] is NSNull)
    XCTAssertNil(SensorHousing.exclusionRect(of: UIScreen.main))
    XCTAssertNil(SystemChrome.screenCornerRadius(of: UIScreen.main))
    let observer = SystemChromeObserver()
    observer.attach(to: UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 852)))
    XCTAssertNil(observer.current?.glassTintAmount)
    observer.detach()
    #else
    throw XCTSkip("Runs when LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS is set")
    #endif
  }

  @MainActor
  func testSensorHousingEstimatesIslandAndNotchFromSafeAreaInsets() {
    final class InsetWindow: UIWindow {
      var stubbedSafeAreaInsets: UIEdgeInsets = .zero
      override var safeAreaInsets: UIEdgeInsets { stubbedSafeAreaInsets }
    }

    let bounds = CGRect(x: 0, y: 0, width: 393, height: 852)
    let window = InsetWindow(frame: bounds)

    let islandInsets = UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0)
    window.stubbedSafeAreaInsets = islandInsets
    if case .island(let rect) = SensorHousing.estimate(window: window, bounds: bounds) {
      XCTAssertEqual(rect.midX, bounds.midX, accuracy: 0.01)
      XCTAssertGreaterThan(rect.minY, 0)
      XCTAssertLessThan(rect.maxY, islandInsets.top)
      XCTAssertFalse(rect.isEmpty)
    } else {
      XCTFail("Expected a Dynamic Island estimate for an island-sized top inset")
    }

    let notchInsets = UIEdgeInsets(top: 47, left: 0, bottom: 34, right: 0)
    window.stubbedSafeAreaInsets = notchInsets
    if case .notch(let rect) = SensorHousing.estimate(window: window, bounds: bounds) {
      XCTAssertEqual(rect.midX, bounds.midX, accuracy: 0.01)
      XCTAssertEqual(rect.minY, 0)
      XCTAssertLessThanOrEqual(rect.maxY, notchInsets.top)
      XCTAssertFalse(rect.isEmpty)
    } else {
      XCTFail("Expected a notch estimate for a notch-sized top inset")
    }

    window.stubbedSafeAreaInsets = UIEdgeInsets(top: 20, left: 0, bottom: 0, right: 0)
    XCTAssertNil(SensorHousing.estimate(window: window, bounds: bounds))
  }
}
