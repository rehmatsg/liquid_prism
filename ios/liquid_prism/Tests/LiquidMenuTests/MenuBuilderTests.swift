import UIKit
import XCTest

@testable import liquid_prism

@MainActor
@available(iOS 17.4, *)
final class MenuBuilderTests: XCTestCase {

  private func build(_ spec: MenuSpec) -> UIMenu {
    MenuBuilder.menu(from: spec) { _ in }
  }

  private func actions(in menu: UIMenu) -> [UIAction] {
    menu.children.flatMap { child -> [UIAction] in
      if let action = child as? UIAction { return [action] }
      if let section = child as? UIMenu {
        return section.children.compactMap { $0 as? UIAction }
      }
      return []
    }
  }

  private func topLevelMenus(in menu: UIMenu) -> [UIMenu] {
    menu.children.compactMap { $0 as? UIMenu }
  }


  func testFlatActionsBecomeOneInlineRun() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(id: "a", title: "A")),
      .action(MenuAction(id: "b", title: "B")),
    ]))
    let sections = topLevelMenus(in: menu)
    XCTAssertEqual(sections.count, 1)
    XCTAssertTrue(sections[0].options.contains(.displayInline))
    XCTAssertEqual(actions(in: menu).map(\.title), ["A", "B"])
  }

  func testDividersSplitChildrenIntoInlineSections() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(id: "a", title: "A")),
      .divider,
      .action(MenuAction(id: "b", title: "B")),
      .divider,
      .action(MenuAction(id: "c", title: "C")),
    ]))
    let sections = topLevelMenus(in: menu)
    XCTAssertEqual(sections.count, 3)
    XCTAssertTrue(sections.allSatisfy { $0.options.contains(.displayInline) })
    XCTAssertEqual(actions(in: sections[0]).map(\.title), ["A"])
    XCTAssertEqual(actions(in: sections[2]).map(\.title), ["C"])
  }

  func testEdgeDividersAreTrimmed() {
    let menu = build(MenuSpec(children: [
      .divider,
      .action(MenuAction(id: "a", title: "A")),
      .divider,
    ]))
    XCTAssertEqual(topLevelMenus(in: menu).count, 1)
    XCTAssertEqual(actions(in: menu).map(\.title), ["A"])
  }

  func testExplicitSectionKeepsTitleAndOptions() {
    let menu = build(MenuSpec(children: [
      .section(MenuSpec(
        title: "Group",
        options: MenuOptions(singleSelection: true),
        children: [.action(MenuAction(id: "a", title: "A"))]
      )),
    ]))
    let section = topLevelMenus(in: menu).first
    XCTAssertEqual(section?.title, "Group")
    XCTAssertTrue(section?.options.contains(.singleSelection) ?? false)
    XCTAssertTrue(section?.options.contains(.displayInline) ?? false)
  }

  func testSubmenuIsNavigableNotInline() {
    let menu = build(MenuSpec(children: [
      .submenu(MenuSpec(title: "More", children: [
        .action(MenuAction(id: "a", title: "A"))
      ])),
    ]))
    let submenu = topLevelMenus(in: topLevelMenus(in: menu).first ?? UIMenu()).first
    XCTAssertEqual(submenu?.title, "More")
    XCTAssertFalse(submenu?.options.contains(.displayInline) ?? true)
  }

  func testDeferredBecomesDeferredElement() {
    let menu = build(MenuSpec(children: [
      .deferred(MenuDeferred(id: "d") { [] }),
    ]))
    let inner = topLevelMenus(in: menu).first
    XCTAssertTrue(inner?.children.first is UIDeferredMenuElement)
  }


  func testActionAttributes() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(
        id: "a", title: "A",
        isDestructive: true, isDisabled: true, isHidden: false,
        keepsMenuPresented: true)),
    ]))
    let action = actions(in: menu).first!
    XCTAssertTrue(action.attributes.contains(.destructive))
    XCTAssertTrue(action.attributes.contains(.disabled))
    XCTAssertTrue(action.attributes.contains(.keepsMenuPresented))
    XCTAssertFalse(action.attributes.contains(.hidden))
  }

  func testActionStates() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(id: "a", title: "A", state: .on)),
      .action(MenuAction(id: "b", title: "B", state: .mixed)),
    ]))
    let acts = actions(in: menu)
    XCTAssertEqual(acts[0].state, .on)
    XCTAssertEqual(acts[1].state, .mixed)
  }

  func testDiscoverabilityTitlePropagates() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(id: "a", title: "A", discoverabilityTitle: "Tap A")),
    ]))
    XCTAssertEqual(actions(in: menu).first?.discoverabilityTitle, "Tap A")
  }

  func testActionSubtitlePropagates() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(id: "a", title: "A", subtitle: "Second line")),
      .action(MenuAction(id: "b", title: "B")),
    ]))
    let acts = actions(in: menu)
    XCTAssertEqual(acts[0].subtitle, "Second line")
    XCTAssertNil(acts[1].subtitle)
  }

  func testSubmenuSubtitlePropagates() {
    let menu = build(MenuSpec(children: [
      .submenu(MenuSpec(title: "More", subtitle: "Three options", children: [
        .action(MenuAction(id: "a", title: "A"))
      ])),
    ]))
    let submenu = topLevelMenus(in: topLevelMenus(in: menu).first ?? UIMenu()).first
    XCTAssertEqual(submenu?.subtitle, "Three options")
  }

  func testDeferredSubtitlePropagates() {
    let menu = build(MenuSpec(children: [
      .deferred(MenuDeferred(id: "d", subtitle: "Fetching") { [] }),
    ]))
    let deferred = topLevelMenus(in: menu).first?.children.first
    XCTAssertEqual(deferred?.subtitle, "Fetching")
  }

  func testSubtitleTakesPartInEquality() {
    XCTAssertNotEqual(
      MenuAction(id: "a", title: "A", subtitle: "x"),
      MenuAction(id: "a", title: "A")
    )
    XCTAssertNotEqual(
      MenuSpec(title: "M", subtitle: "x"),
      MenuSpec(title: "M")
    )
    XCTAssertNotEqual(
      MenuElement.deferred(MenuDeferred(id: "d", subtitle: "x") { [] }),
      MenuElement.deferred(MenuDeferred(id: "d") { [] })
    )
  }

  func testActionIdentifierCarriesWireId() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(id: "pick-me", title: "Pick")),
    ]))
    XCTAssertEqual(actions(in: menu).first?.identifier.rawValue, "pick-me")
  }


  func testMenuIdentifierAndTitle() {
    let menu = build(MenuSpec(title: "Root", identifier: "root", children: []))
    XCTAssertEqual(menu.title, "Root")
    XCTAssertEqual(menu.identifier, UIMenu.Identifier("root"))
  }

  func testPreferredElementSize() {
    let menu = build(MenuSpec(preferredElementSize: .small, children: [
      .action(MenuAction(id: "a", title: "A")),
    ]))
    XCTAssertEqual(menu.preferredElementSize, .small)
  }

  func testSFSymbolIconProducesImage() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(
        id: "a", title: "A",
        image: .sfSymbol(SFSymbolIcon(name: "star.fill")))),
    ]))
    XCTAssertNotNil(actions(in: menu).first?.image)
  }

  func testUnknownSymbolNameDoesNotCrash() {
    let menu = build(MenuSpec(children: [
      .action(MenuAction(
        id: "a", title: "A",
        image: .sfSymbol(SFSymbolIcon(name: "not.a.symbol")))),
    ]))
    XCTAssertEqual(actions(in: menu).count, 1)
  }

  func testImageIconRoundTrip() {
    let image = UIImage(systemName: "star")!
    let menu = build(MenuSpec(children: [
      .action(MenuAction(id: "a", title: "A", image: .image(image, templated: false))),
    ]))
    XCTAssertNotNil(actions(in: menu).first?.image)
  }

  func testImageIconUsesTheWirePixelRatio() throws {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let bitmap = UIGraphicsImageRenderer(size: CGSize(width: 54, height: 54), format: format)
      .pngData { context in
        UIColor.red.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 54, height: 54))
      }

    func image(_ wire: [String: Any]) throws -> UIImage? {
      if case .image(let image, _) = try XCTUnwrap(MenuIcon(imageBytes: bitmap, wire: wire)) {
        return image
      }
      return nil
    }

    let dense = try XCTUnwrap(image(["pixelRatio": 3.0]))
    XCTAssertEqual(dense.scale, 3)
    XCTAssertEqual(dense.size.width * dense.scale, 54)

    let invalid: [Any] = [0.5, 0.0, -2.0, Double.nan, Double.infinity, "3"]
    for ratio in invalid {
      XCTAssertEqual(try image(["pixelRatio": ratio])?.scale, 1, "\(ratio)")
    }
    XCTAssertEqual(try image([:])?.scale, 1)
  }
}
