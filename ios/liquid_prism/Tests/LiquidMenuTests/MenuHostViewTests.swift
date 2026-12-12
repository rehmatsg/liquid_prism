import XCTest
@testable import liquid_prism

@MainActor
final class MenuHostViewTests: XCTestCase {
  func testReportsSizeChangesAfterFirstLayout() {
    let host = MenuHostView(frame: CGRect(x: 0, y: 0, width: 466, height: 678))
    var resizes = 0
    host.onResize = { resizes += 1 }

    host.layoutSubviews()
    XCTAssertEqual(resizes, 0, "the first layout is not a resize")

    host.layoutSubviews()
    XCTAssertEqual(resizes, 0, "relayout at the same size is not a resize")

    host.frame.size = CGSize(width: 669, height: 951)
    host.layoutSubviews()
    XCTAssertEqual(resizes, 1)
  }

  func testIgnoresGrowthFromZeroSize() {
    let host = MenuHostView(frame: .zero)
    var resizes = 0
    host.onResize = { resizes += 1 }
    host.layoutSubviews()
    host.frame.size = CGSize(width: 402, height: 874)
    host.layoutSubviews()
    XCTAssertEqual(resizes, 0)
  }

  func testOverlayHostsAreIsolatedPerInstanceAndResetOnDetach() throws {
    let windowA = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    let rootA = UIViewController()
    windowA.rootViewController = rootA
    rootA.loadViewIfNeeded()

    let windowB = UIWindow(frame: CGRect(x: 0, y: 0, width: 430, height: 932))
    let rootB = UIViewController()
    windowB.rootViewController = rootB
    rootB.loadViewIfNeeded()

    let hostA = MenuOverlayHost()
    let hostB = MenuOverlayHost()
    var resizesA = 0
    var resizesB = 0
    hostA.preferredWindow = { windowA }
    hostA.onResize = { resizesA += 1 }
    hostB.preferredWindow = { windowB }
    hostB.onResize = { resizesB += 1 }

    XCTAssertTrue(hostA.ensureInstalled())
    XCTAssertTrue(hostB.ensureInstalled())
    let viewA = try XCTUnwrap(hostA.hostView)
    let viewB = try XCTUnwrap(hostB.hostView)
    XCTAssertFalse(viewA === viewB)
    XCTAssertTrue(viewA.superview === rootA.view)
    XCTAssertTrue(viewB.superview === rootB.view)

    viewA.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
    viewA.layoutSubviews()
    viewA.frame = CGRect(x: 0, y: 0, width: 420, height: 844)
    viewA.layoutSubviews()
    XCTAssertEqual(resizesA, 1)
    XCTAssertEqual(resizesB, 0)

    viewA.overrideUserInterfaceStyle = .dark
    hostA.detach()
    XCTAssertNil(hostA.hostView)
    XCTAssertNil(hostA.preferredWindow)
    XCTAssertNil(hostA.onResize)
    XCTAssertNil(viewA.superview)
    XCTAssertEqual(viewA.overrideUserInterfaceStyle, .unspecified)
    XCTAssertTrue(hostB.hostView === viewB)
    XCTAssertTrue(viewB.superview === rootB.view)

    hostB.detach()
    XCTAssertNil(hostB.hostView)
    XCTAssertNil(viewB.superview)
  }

  func testPresenterResetsHostInterfaceStyleOnDismissal() async throws {
    guard MenuPresenter.isSupported else { throw XCTSkip("requires iOS 17.4+") }
    let host = UIView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    host.overrideUserInterfaceStyle = .dark
    let presenter = MenuPresenter()
    let dismissed = expectation(description: "menu dismissed")
    let spec = MenuSpec(children: [.action(MenuAction(id: "a", title: "A"))])

    XCTAssertTrue(
      presenter.present(
        spec,
        at: .point(CGPoint(x: 100, y: 200)),
        in: host,
        onAction: { _ in },
        onLifecycle: { event in
          if event == .dismissed { dismissed.fulfill() }
        }
      )
    )

    await fulfillment(of: [dismissed], timeout: 5)
    XCTAssertEqual(host.overrideUserInterfaceStyle, .unspecified)
    XCTAssertFalse(presenter.isPresented)
  }
}
