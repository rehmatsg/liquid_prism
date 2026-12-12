import XCTest
@testable import liquid_prism

@MainActor
@available(iOS 17.4, *)
final class MenuPresentationTests: XCTestCase {

  func testPresentAtPointPresentsMenu() async throws {
    guard MenuPresenter.isSupported else { throw XCTSkip("requires iOS 17.4+") }
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }

    let presenter = MenuPresenter()
    let presented = expectation(description: "menu presented")
    let dismissed = expectation(description: "menu dismissed")

    let spec = MenuSpec(children: [
      .action(MenuAction(id: "alpha", title: "Alpha")),
      .action(MenuAction(id: "beta", title: "Beta")),
    ])

    let accepted = presenter.present(
      spec,
      at: .point(CGPoint(x: 200, y: 400)),
      in: host,
      onAction: { _ in },
      onLifecycle: { event in
        switch event {
        case .presented: presented.fulfill()
        case .dismissed: dismissed.fulfill()
        }
      }
    )
    XCTAssertTrue(accepted)

    await fulfillment(of: [presented], timeout: 5)
    XCTAssertTrue(presenter.isPresented)

    presenter.dismiss()
    await fulfillment(of: [dismissed], timeout: 5)
    XCTAssertFalse(presenter.isPresented)
  }

  func testPresentAtRectPresentsMenu() async throws {
    guard MenuPresenter.isSupported else { throw XCTSkip("requires iOS 17.4+") }
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }

    let presenter = MenuPresenter()
    let presented = expectation(description: "menu presented")

    let spec = MenuSpec(children: [.action(MenuAction(id: "a", title: "A"))])
    presenter.present(
      spec,
      at: .rect(CGRect(x: 150, y: 380, width: 120, height: 44)),
      in: host,
      onAction: { _ in },
      onLifecycle: { if $0 == .presented { presented.fulfill() } }
    )

    await fulfillment(of: [presented], timeout: 5)
    presenter.dismiss()
  }

  func testReplaceWhilePresented() async throws {
    guard MenuPresenter.isSupported else { throw XCTSkip("requires iOS 17.4+") }
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }

    let presenter = MenuPresenter()
    var firstEvents: [MenuLifecycleEvent] = []
    let secondPresented = expectation(description: "second menu presented")

    let spec = MenuSpec(children: [.action(MenuAction(id: "a", title: "A"))])
    presenter.present(spec, at: .point(CGPoint(x: 100, y: 300)), in: host, onAction: { _ in }) {
      firstEvents.append($0)
    }

    presenter.present(spec, at: .point(CGPoint(x: 200, y: 500)), in: host, onAction: { _ in }) {
      if $0 == .presented { secondPresented.fulfill() }
    }

    await fulfillment(of: [secondPresented], timeout: 5)
    presenter.dismiss()
  }

  func testReplacementThatNeverAppearsClearsPresentedState() async throws {
    guard MenuPresenter.isSupported else { throw XCTSkip("requires iOS 17.4+") }
    let (window, host) = try makeWindowHost()
    defer { window.isHidden = true }

    let presenter = MenuPresenter()
    let presented = expectation(description: "first menu presented")
    let abandoned = expectation(description: "second menu reported dismissed")

    let spec = MenuSpec(children: [.action(MenuAction(id: "a", title: "A"))])
    presenter.present(spec, at: .point(CGPoint(x: 100, y: 300)), in: host, onAction: { _ in }) {
      if $0 == .presented { presented.fulfill() }
    }
    await fulfillment(of: [presented], timeout: 5)

    presenter.present(spec, at: .point(CGPoint(x: 10, y: 10)), in: UIView(), onAction: { _ in }) {
      if $0 == .dismissed { abandoned.fulfill() }
    }
    await fulfillment(of: [abandoned], timeout: 5)
    XCTAssertFalse(presenter.isPresented)
  }

  func testActionSelectionRoutesId() async throws {
    let spec = MenuSpec(children: [
      .action(MenuAction(id: "one", title: "One")),
      .submenu(MenuSpec(title: "More", children: [
        .action(MenuAction(id: "nested", title: "Nested")),
      ])),
    ])
    let menu = MenuBuilder.menu(from: spec) { _ in }

    guard let section = menu.children.first as? UIMenu,
          let action = section.children.first as? UIAction else {
      return XCTFail("expected inline section with action")
    }
    XCTAssertEqual(action.identifier.rawValue, "one")

    guard let sub = section.children[1] as? UIMenu,
          let nestedSection = sub.children.first as? UIMenu,
          let nestedAction = nestedSection.children.first as? UIAction else {
      return XCTFail("expected nested submenu structure")
    }
    XCTAssertEqual(nestedAction.identifier.rawValue, "nested")
  }
}
