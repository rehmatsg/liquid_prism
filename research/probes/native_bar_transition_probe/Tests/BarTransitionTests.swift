import XCTest

/// Drives push, pop and interactive back swipes for one scene; the scene name comes from `SCENE`.
final class BarTransitionTests: XCTestCase {
    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var scene: String { env["SCENE"] ?? "same" }
    private var extraArgs: [String] { (env["APP_ARGS"] ?? "").split(separator: " ").map(String.init) }
    private var app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
    }

    private func shot(_ name: String) {
        guard let dir = env["PROBE_OUT"] else { return }
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let url = URL(fileURLWithPath: dir).appendingPathComponent("\(scene)\(env["SUFFIX"] ?? "")-\(name).png")
        try? data.write(to: url)
    }

    private func launch(_ run: String) {
        app.launchArguments = ["--scene", scene, "--run", run] + extraArgs
        app.launch()
        sleep(2)
    }

    private var window: XCUIElement { app.windows.firstMatch }

    private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    private func push() {
        app.buttons["push"].firstMatch.tap()
        sleep(2)
    }

    private func back() {
        let button = app.navigationBars.buttons["BackButton"].firstMatch
        if button.exists { button.tap() } else { point(36, 84).tap() }
        sleep(2)
    }

    private func swipe(to x: CGFloat, hold: TimeInterval) {
        let y = window.frame.height * 0.5
        point(1, y).press(forDuration: 0.05, thenDragTo: point(x, y), withVelocity: XCUIGestureVelocity(160), thenHoldForDuration: hold)
        sleep(2)
    }

    func testPush() {
        launch("push")
        shot("restA")
        push()
        shot("restB")
        app.terminate()
    }

    func testPop() {
        launch("pop")
        push()
        back()
        app.terminate()
    }

    func testSwipeComplete() {
        launch("swipeComplete")
        push()
        swipe(to: window.frame.width * 0.62, hold: 1.5)
        app.terminate()
    }

    func testSwipeHalf() {
        launch("swipeHalf")
        push()
        swipe(to: window.frame.width * 0.5, hold: 1.5)
        app.terminate()
    }

    func testSwipeCancel() {
        launch("swipeCancel")
        push()
        swipe(to: window.frame.width * 0.35, hold: 1.5)
        app.terminate()
    }

    func testPresent() {
        launch("present")
        shot("restA")
        app.buttons["present"].firstMatch.tap()
        usleep(150_000)
        shot("presenting")
        sleep(2)
        shot("presented")
        app.buttons["close"].firstMatch.tap()
        sleep(2)
        app.terminate()
    }
}
