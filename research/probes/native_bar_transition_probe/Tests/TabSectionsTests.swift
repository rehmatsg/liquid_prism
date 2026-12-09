import XCTest

/// Steps through the sidebar-adaptable tab view: rest, sidebar shown, edit mode, a reorder and a hide.
final class TabSectionsTests: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var scene: String { env["SCENE"] ?? "sections" }
    private var extraArgs: [String] { (env["APP_ARGS"] ?? "").split(separator: " ").map(String.init) }
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
    }

    private func record(_ name: String) {
        usleep(600_000)
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName("dev.prism.bartransition.snap" as CFString), nil, nil, true)
        guard let dir = env["PROBE_OUT"] else { return }
        let base = URL(fileURLWithPath: dir).appendingPathComponent("\(scene)\(env["SUFFIX"] ?? "")-\(name)")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: base.appendingPathExtension("png"))
        try? app.debugDescription.write(to: base.appendingPathExtension("txt"), atomically: true, encoding: .utf8)
        usleep(400_000)
    }

    private func launch(_ run: String, reset: Bool = true) {
        app.launchArguments = ["--scene", scene, "--run", run] + (reset ? ["--reset"] : []) + extraArgs
        app.launch()
        sleep(3)
    }

    private func tapFirst(_ labels: [String]) -> Bool {
        for label in labels {
            let button = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@ OR identifier CONTAINS[c] %@", label, label)).firstMatch
            if button.exists && button.isHittable { button.tap(); sleep(2); return true }
        }
        return false
    }

    func testRest() {
        launch("rest")
        record("1-rest")
        let library = app.buttons["Library"].firstMatch
        if library.exists { library.tap(); sleep(2); record("2-library-tapped") }
        app.terminate()
    }

    func testSidebar() {
        launch("sidebar")
        _ = tapFirst(["Show Sidebar", "Sidebar"])
        record("1-sidebar")
        let header = app.staticTexts["Library"].firstMatch
        if header.exists { header.tap(); sleep(2); record("2-header-tapped") }
        let collapse = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Library'")).allElementsBoundByIndex
        for button in collapse where button.isHittable && button.frame.minX < 300 {
            button.tap(); sleep(2); record("3-library-button-tapped"); break
        }
        app.terminate()
    }

    private func header(_ title: String) -> XCUIElement {
        let buttons = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", title)).allElementsBoundByIndex
        if let button = buttons.first(where: { $0.isHittable && $0.frame.minX < 300 }) { return button }
        return app.staticTexts[title].firstMatch
    }

    /// Collapses and expands the Library section three times, pausing between taps, for per-frame timing.
    func testCollapse() {
        launch("collapse")
        _ = tapFirst(["Show Sidebar", "Sidebar"])
        record("1-sidebar")
        for cycle in 1...3 {
            header("Library").tap()
            sleep(2)
            record("\(cycle)-collapsed")
            header("Library").tap()
            sleep(2)
            record("\(cycle)-expanded")
        }
        app.terminate()
    }

    /// Selects a tab inside Library, then collapses and expands the section.
    func testCollapseSelected() {
        launch("collapseSelected")
        _ = tapFirst(["Show Sidebar", "Sidebar"])
        cell("Songs").tap()
        sleep(2)
        if !header("Library").exists { _ = tapFirst(["Show Sidebar", "Sidebar"]) }
        record("1-songs-selected")
        header("Library").tap()
        sleep(2)
        record("2-library-collapsed")
        cell("Home").tap()
        sleep(2)
        if !header("Library").exists { _ = tapFirst(["Show Sidebar", "Sidebar"]) }
        record("3-home-selected")
        header("Library").tap()
        sleep(2)
        record("4-library-expanded")
        app.terminate()
    }

    /// Enters and leaves edit mode, then toggles, reorders and resets, pausing between steps for per-frame timing.
    func testEditMotion() {
        launch("editMotion")
        _ = tapFirst(["Show Sidebar", "Sidebar"])
        record("1-sidebar")
        _ = tapFirst(["Edit"])
        record("2-editing")
        _ = tapFirst(["Done"])
        record("3-done")
        _ = tapFirst(["Edit"])
        record("4-editing")
        cell("Recent").tap()
        sleep(2)
        record("5-recent-off")
        cell("Recent").tap()
        sleep(2)
        record("6-recent-on")
        let handle = app.buttons["Reorder Artists"].firstMatch
        let albums = cell("Albums")
        if handle.exists && albums.exists {
            handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.6, thenDragTo: albums.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)), withVelocity: 200, thenHoldForDuration: 0.8)
            sleep(2)
        }
        record("7-reordered")
        cell("Home").tap()
        sleep(2)
        record("8-home-off")
        _ = tapFirst(["Reset"])
        record("9-reset")
        _ = tapFirst(["Done"])
        record("10-done")
        app.terminate()
    }

    /// Hides the selected tab in edit mode, then selects another tab after Done.
    func testHideSelected() {
        launch("hideSelected")
        _ = tapFirst(["Show Sidebar", "Sidebar"])
        _ = tapFirst(["Edit"])
        record("1-editing")
        cell("Home").tap()
        sleep(2)
        record("2-home-off")
        _ = tapFirst(["Done"])
        record("3-done")
        cell("Settings").tap()
        sleep(2)
        if !cell("Settings").exists { _ = tapFirst(["Show Sidebar", "Sidebar"]) }
        record("4-settings-selected")
        app.terminate()
    }

    func testEdit() {
        launch("edit")
        _ = tapFirst(["Show Sidebar", "Sidebar"])
        record("1-sidebar")
        if tapFirst(["Edit"]) { record("2-editing") }
        app.terminate()
    }

    private func cell(_ label: String) -> XCUIElement { app.cells.matching(NSPredicate(format: "label == %@", label)).firstMatch }

    func testEditFlow() {
        launch("editFlow")
        _ = tapFirst(["Show Sidebar", "Sidebar"])
        _ = tapFirst(["Edit"])
        record("1-editing")
        cell("Recent").tap()
        sleep(1)
        record("2-recent-tapped")
        cell("Home").tap()
        sleep(1)
        record("3-home-tapped")
        let handle = app.buttons["Reorder Artists"].firstMatch
        let albums = cell("Albums")
        if handle.exists && albums.exists {
            handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.6, thenDragTo: albums.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)), withVelocity: 200, thenHoldForDuration: 0.8)
            sleep(2)
        }
        record("4-artists-reordered")
        let songs = cell("Songs")
        let library = app.buttons.matching(NSPredicate(format: "label == 'Library'")).firstMatch
        if songs.exists && library.exists {
            songs.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 1.0, thenDragTo: library.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5)), withVelocity: 300, thenHoldForDuration: 1.2)
            sleep(2)
        }
        record("5-songs-dragged-to-bar")
        _ = tapFirst(["Done"])
        record("6-done")
        app.terminate()
        launch("editFlowRelaunch", reset: false)
        record("7-relaunch-rest")
        _ = tapFirst(["Show Sidebar", "Sidebar"])
        record("8-relaunch-sidebar")
        app.terminate()
    }

    func testCompact() {
        launch("compact")
        record("1-rest")
        let library = app.buttons.matching(NSPredicate(format: "label == 'Library'")).firstMatch
        if library.exists { library.tap(); sleep(2); record("2-library-tapped") }
        let more = app.buttons.matching(NSPredicate(format: "label == 'More'")).firstMatch
        if more.exists { more.tap(); sleep(2); record("3-more-tapped") }
        let edit = app.buttons.matching(NSPredicate(format: "label == 'Edit'")).firstMatch
        if edit.exists { edit.tap(); sleep(2); record("4-more-edit") }
        app.terminate()
    }
}
