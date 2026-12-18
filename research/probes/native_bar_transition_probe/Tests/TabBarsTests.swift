import XCTest

/// Switches from tab Alpha to tab Beta and back, at rest and after scrolling Alpha.
final class TabBarsTests: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var scene: String { env["SCENE"] ?? "tab-title-inline-none" }
    private var extraArgs: [String] { (env["APP_ARGS"] ?? "").split(separator: " ").map(String.init) }
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
    }

    private func record(_ name: String) {
        guard let dir = env["PROBE_OUT"] else { return }
        let base = URL(fileURLWithPath: dir).appendingPathComponent("\(scene)\(env["SUFFIX"] ?? "")-\(name)")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: base.appendingPathExtension("png"))
    }

    private func launch(_ run: String) {
        app.launchArguments = ["--scene", scene, "--run", run] + extraArgs
        app.launch()
        sleep(3)
    }

    private func tab(_ label: String) -> XCUIElement {
        let bar = app.tabBars.buttons[label].firstMatch
        if bar.exists { return bar }
        return app.buttons.matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    private func switchAndBack(_ prefix: String) {
        record("\(prefix)1-alpha")
        tab("Beta").tap()
        sleep(2)
        record("\(prefix)2-beta")
        tab("Alpha").tap()
        sleep(2)
        record("\(prefix)3-alpha-again")
    }

    func testSwitch() {
        launch("switch")
        switchAndBack("")
        app.terminate()
    }

    func testSwitchScrolled() {
        launch("switchScrolled")
        app.scrollViews.firstMatch.swipeUp()
        sleep(2)
        switchAndBack("scrolled-")
        app.terminate()
    }
}
