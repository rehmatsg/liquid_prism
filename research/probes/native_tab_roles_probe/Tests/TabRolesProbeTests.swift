import XCTest

/// Drives the tab role scenes with real gestures. `PROBE_ARGS` adds launch arguments, `PROBE_OUT` receives screenshots, markers and accessibility dumps.
final class TabRolesProbeTests: XCTestCase {
    var app = XCUIApplication()
    var prefix = "case"
    var markers: [String] = []

    var outDirectory: URL? {
        guard let dir = ProcessInfo.processInfo.environment["PROBE_OUT"] else { return nil }
        let url = URL(fileURLWithPath: dir)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func mark(_ name: String) {
        markers.append(String(format: "%.4f %@", ProcessInfo.processInfo.systemUptime, name))
        guard let out = outDirectory else { return }
        try? markers.joined(separator: "\n").write(to: out.appendingPathComponent("\(prefix)-markers.txt"), atomically: true, encoding: .utf8)
    }

    func shot(_ state: String) {
        mark("shot \(state)")
        guard let out = outDirectory else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: out.appendingPathComponent("\(prefix)-\(state).png"))
    }

    func accessibility(_ state: String) {
        guard let out = outDirectory else { return }
        try? app.debugDescription.write(to: out.appendingPathComponent("\(prefix)-\(state)-ax.txt"), atomically: true, encoding: .utf8)
    }

    func launch(_ name: String, _ extra: [String] = []) {
        prefix = name
        markers = []
        let env = ProcessInfo.processInfo.environment["PROBE_ARGS"].map { $0.split(separator: " ").map(String.init) } ?? []
        app.launchArguments = env + extra
        app.launch()
        mark("launched")
        sleep(3)
    }

    func tab(_ label: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[label]
        if inBar.exists { return inBar }
        return app.buttons[label].firstMatch
    }

    var window: XCUIElement { app.windows.firstMatch }

    func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    func drag(from y0: CGFloat, to y1: CGFloat, velocity: XCUIGestureVelocity, hold: TimeInterval = 0.5) {
        point(200, y0).press(forDuration: 0.05, thenDragTo: point(200, y1), withVelocity: velocity, thenHoldForDuration: hold)
    }

    func testRest() {
        launch("rest")
        shot("rest")
        accessibility("rest")
        app.terminate()
    }

    func testProminentTap() {
        launch("prominentTap")
        shot("rest")
        accessibility("rest")
        mark("tap Add")
        tab("Add").tap()
        usleep(150_000)
        shot("add-150ms")
        sleep(2)
        shot("add")
        accessibility("add")
        mark("tap Library")
        tab("Library").tap()
        sleep(2)
        shot("library")
        mark("tap Add again")
        tab("Add").tap()
        sleep(2)
        shot("add-from-library")
        app.terminate()
    }

    func testSearchTap() {
        launch("searchTap")
        shot("rest")
        accessibility("rest")
        mark("tap Search")
        tab("Search").tap()
        usleep(300_000)
        shot("search-300ms")
        sleep(3)
        shot("search")
        accessibility("search")
        if !app.keyboards.firstMatch.waitForExistence(timeout: 1) {
            let field = app.searchFields.firstMatch
            if field.exists {
                mark("tap field")
                field.tap()
                usleep(300_000)
                shot("field-300ms")
                sleep(2)
                shot("field")
                accessibility("field")
            }
        }
        mark("type")
        if app.keyboards.firstMatch.waitForExistence(timeout: 2) { app.typeText("Row 1") } else { mark("no keyboard") }
        sleep(2)
        shot("typed")
        let cancel = app.buttons["Cancel"].firstMatch
        let close = app.buttons["Close"].firstMatch
        mark("dismiss")
        if cancel.exists { cancel.tap() } else if close.exists { close.tap() } else if app.keyboards.firstMatch.exists { app.keyboards.buttons["search"].firstMatch.tap() }
        sleep(3)
        shot("dismissed")
        accessibility("dismissed")
        mark("tap Home")
        tab("Home").tap()
        sleep(3)
        shot("home")
        mark("tap Search again")
        tab("Search").tap()
        sleep(3)
        shot("search-again")
        app.terminate()
    }

    func testMinimizeSteps() {
        launch("minimizeSteps")
        shot("rest")
        for step in 1...8 {
            mark("step down \(step)")
            drag(from: 560, to: 540, velocity: 40, hold: 1.2)
            shot("down\(step)")
        }
        accessibility("after-down")
        for step in 1...4 {
            mark("step up \(step)")
            drag(from: 540, to: 560, velocity: 40, hold: 1.2)
            shot("up\(step)")
        }
        app.terminate()
    }

    func testMinimizeSlowLong() {
        launch("minimizeSlowLong")
        shot("rest")
        mark("slow drag 60")
        drag(from: 700, to: 300, velocity: 60, hold: 1.5)
        shot("after-slow60")
        mark("slow drag back 60")
        drag(from: 300, to: 700, velocity: 60, hold: 1.5)
        shot("after-back60")
        mark("drag 200")
        drag(from: 700, to: 300, velocity: 200, hold: 1.5)
        shot("after-200")
        mark("drag back 200")
        drag(from: 300, to: 700, velocity: 200, hold: 1.5)
        shot("after-back200")
        app.terminate()
    }

    func testMinimizedTrailingTap() {
        launch("trailingTap")
        mark("swipe up")
        drag(from: 650, to: 350, velocity: .default, hold: 0.1)
        sleep(2)
        shot("minimized")
        mark("tap trailing circle")
        point(350, 822).tap()
        usleep(400_000)
        shot("tap-400ms")
        sleep(3)
        shot("after-tap")
        accessibility("after-tap")
        app.terminate()
    }

    func testMinimizeCycle() {
        launch("minimizeCycle")
        shot("rest")
        accessibility("rest")
        mark("swipe up")
        drag(from: 650, to: 350, velocity: .default, hold: 0.1)
        sleep(2)
        shot("minimized")
        accessibility("minimized")
        mark("swipe down small")
        drag(from: 350, to: 450, velocity: .default, hold: 0.1)
        sleep(2)
        shot("after-scroll-down")
        mark("swipe up again")
        drag(from: 650, to: 350, velocity: .default, hold: 0.1)
        sleep(2)
        shot("minimized2")
        mark("tap minimized bar")
        point(60, 820).tap()
        sleep(2)
        shot("after-tap")
        accessibility("after-tap")
        mark("swipe up third")
        drag(from: 650, to: 350, velocity: .default, hold: 0.1)
        sleep(2)
        shot("minimized3")
        mark("status bar tap")
        point(200, 10).tap()
        sleep(3)
        shot("after-scroll-to-top")
        app.terminate()
    }

    func testMinimizeUp() {
        launch("minimizeUp")
        shot("rest")
        mark("swipe up")
        drag(from: 650, to: 350, velocity: .default, hold: 0.1)
        sleep(2)
        shot("after-up")
        mark("swipe down")
        drag(from: 350, to: 550, velocity: .default, hold: 0.1)
        sleep(2)
        shot("after-down")
        mark("swipe up 2")
        drag(from: 650, to: 350, velocity: .default, hold: 0.1)
        sleep(2)
        shot("after-up2")
        app.terminate()
    }

    func swipeToMinimize() {
        drag(from: 650, to: 350, velocity: .default, hold: 0.1)
    }

    func testMotionMinimizeTap() {
        launch("motionMinimizeTap")
        mark("swipe up")
        swipeToMinimize()
        sleep(3)
        shot("minimized")
        mark("tap minimized")
        tab(ProcessInfo.processInfo.environment["PROBE_SELECTED"] ?? "Home").tap()
        sleep(3)
        shot("restored")
        mark("swipe up 2")
        swipeToMinimize()
        sleep(3)
        mark("hold minimized")
        tab(ProcessInfo.processInfo.environment["PROBE_SELECTED"] ?? "Home").press(forDuration: 0.8)
        mark("released")
        sleep(3)
        shot("restored-hold")
        app.terminate()
    }

    func testMotionMinimizeSlow() {
        launch("motionMinimizeSlow")
        mark("slow drag")
        drag(from: 700, to: 300, velocity: 60, hold: 1.5)
        sleep(3)
        shot("minimized")
        mark("tap minimized")
        tab(ProcessInfo.processInfo.environment["PROBE_SELECTED"] ?? "Home").tap()
        sleep(3)
        shot("restored")
        app.terminate()
    }

    func testMotionMinimizeTop() {
        launch("motionMinimizeTop")
        mark("swipe up")
        swipeToMinimize()
        sleep(3)
        mark("flick down 1")
        drag(from: 350, to: 650, velocity: .fast, hold: 0)
        sleep(3)
        mark("flick down 2")
        drag(from: 350, to: 650, velocity: .fast, hold: 0)
        sleep(3)
        shot("after-flicks")
        mark("swipe up 2")
        swipeToMinimize()
        sleep(3)
        mark("status bar tap")
        point(200, 10).tap()
        sleep(3)
        shot("after-status-bar")
        app.terminate()
    }

    func testMotionSearch() {
        launch("motionSearch")
        for round in 1...(Int(ProcessInfo.processInfo.environment["PROBE_ROUNDS"] ?? "2") ?? 2) {
            mark("tap search \(round)")
            tab("Search").tap()
            sleep(4)
            shot("open\(round)")
            mark("tap close \(round)")
            let close = app.buttons["Close"].firstMatch
            if close.exists { close.tap() } else { mark("no close button") }
            sleep(4)
            shot("closed\(round)")
        }
        app.terminate()
    }

    func testMotionProminent() {
        launch("motionProminent")
        for round in 1...2 {
            mark("tap Add \(round)")
            tab("Add").tap()
            sleep(3)
            mark("tap Library \(round)")
            tab("Library").tap()
            sleep(3)
        }
        shot("end")
        app.terminate()
    }

    func testAccessoryMinimize() {
        launch("accessory")
        shot("rest")
        accessibility("rest")
        mark("swipe up")
        drag(from: 600, to: 300, velocity: .default, hold: 0.1)
        sleep(2)
        shot("minimized")
        accessibility("minimized")
        mark("swipe down")
        drag(from: 300, to: 500, velocity: .default, hold: 0.1)
        sleep(2)
        shot("restored")
        mark("tap Add")
        if tab("Add").exists { tab("Add").tap(); sleep(2); shot("add") }
        app.terminate()
    }
}
