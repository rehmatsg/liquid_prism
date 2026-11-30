import XCTest

final class StretchMergeTests: XCTestCase {
    private func shot(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["PROBE_OUT"] else { return }
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    func testStretchDrags() {
        let app = XCUIApplication()
        app.launchArguments = ["--mode", "stretch"]
        app.launch()
        sleep(2)

        let window = app.windows.firstMatch
        let targets = ["circle56", "capsule140", "rect200"]
        for id in targets {
            let el = app.staticTexts[id]
            guard el.waitForExistence(timeout: 3) else { continue }
            let frame = el.frame
            let start = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX, dy: frame.midY))

            let endX = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX + 120, dy: frame.midY))
            start.press(forDuration: 0.35, thenDragTo: endX, withVelocity: 120, thenHoldForDuration: 0.6)
            usleep(600_000)

            let endY = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX, dy: frame.midY + 120))
            start.press(forDuration: 0.35, thenDragTo: endY, withVelocity: 120, thenHoldForDuration: 0.6)
            usleep(600_000)

            let endDiag = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX + 90, dy: frame.midY + 90))
            start.press(forDuration: 0.35, thenDragTo: endDiag, withVelocity: 120, thenHoldForDuration: 0.6)
            usleep(700_000)
        }
        sleep(2)
        app.terminate()
    }

    func testStretchSweep() {
        let app = XCUIApplication()
        app.launchArguments = ["--mode", "stretch"]
        app.launch()
        sleep(2)

        let window = app.windows.firstMatch
        let el = app.staticTexts["capsule140"]
        XCTAssertTrue(el.waitForExistence(timeout: 3))
        let frame = el.frame
        let start = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX, dy: frame.midY))

        for dist in [20.0, 40.0, 80.0, 140.0] {
            let end = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: frame.midX + dist, dy: frame.midY))
            start.press(forDuration: 0.3, thenDragTo: end, withVelocity: 150, thenHoldForDuration: 0.6)
            usleep(700_000)
        }
        sleep(2)
        app.terminate()
    }

    func testStretchLargeDistances() {
        let app = XCUIApplication()
        app.launchArguments = ["--mode", "stretch"]
        app.launch()
        sleep(2)

        let window = app.windows.firstMatch
        let circle = app.staticTexts["circle56"]
        XCTAssertTrue(circle.waitForExistence(timeout: 3))
        let cf = circle.frame
        let cStart = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: cf.midX, dy: cf.midY))
        for dist in [30.0, 60.0, 120.0, 200.0, 260.0] {
            let end = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: cf.midX + dist, dy: cf.midY))
            cStart.press(forDuration: 0.25, thenDragTo: end, withVelocity: 250, thenHoldForDuration: 0.45)
            usleep(450_000)
        }

        let rect = app.staticTexts["rect200"]
        XCTAssertTrue(rect.waitForExistence(timeout: 3))
        let rf = rect.frame
        let rStart = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: rf.midX, dy: rf.midY))
        for dist in [60.0, 150.0, 240.0] {
            let end = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: rf.midX + dist, dy: rf.midY))
            rStart.press(forDuration: 0.25, thenDragTo: end, withVelocity: 250, thenHoldForDuration: 0.45)
            usleep(450_000)
        }
        sleep(2)
        app.terminate()
    }

    func testSheetRubberBand() {
        let app = XCUIApplication()
        app.launchArguments = ["--mode", "sheet"]
        app.launch()
        sleep(2)

        let window = app.windows.firstMatch
        let header = app.staticTexts["sheetHeader"]
        XCTAssertTrue(header.waitForExistence(timeout: 4))
        let start = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: header.frame.midX, dy: header.frame.midY))
        let toLarge = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: header.frame.midX, dy: 120))
        start.press(forDuration: 0.2, thenDragTo: toLarge, withVelocity: 400, thenHoldForDuration: 0.2)
        sleep(1)

        let headerLarge = app.staticTexts["sheetHeader"]
        let s2 = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: headerLarge.frame.midX, dy: headerLarge.frame.midY + 20))
        let overDrag = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: headerLarge.frame.midX, dy: 20))
        s2.press(forDuration: 0.3, thenDragTo: overDrag, withVelocity: 100, thenHoldForDuration: 0.8)
        sleep(2)
        app.terminate()
    }

    func testMergeSweep() {
        let cases: [(String?, Double)] = [
            (nil, 20),
            (nil, 10),
            ("40", 60),
            ("40", 40),
            ("40", 30),
            ("40", 20),
            ("40", 12),
            ("40", 6),
            ("40", 0),
            ("40", -10),
            ("20", 12),
            ("60", 30),
        ]
        for (spacing, gap) in cases {
            let app = XCUIApplication()
            var args = ["--mode", "merge", "--gap", String(format: "%.0f", gap)]
            if let spacing {
                args += ["--spacing", spacing]
            }
            app.launchArguments = args
            app.launch()
            sleep(1)
            let sLabel = spacing ?? "default"
            shot("merge-s\(sLabel)-g\(String(format: "%.0f", gap))")
            app.terminate()
        }
    }

    func testMergeTintAndShapes() {
        let app = XCUIApplication()
        app.launchArguments = ["--mode", "merge-tint", "--spacing", "40", "--gap", "8"]
        app.launch()
        sleep(1)
        shot("merge-tint-s40-g8")
        app.terminate()

        let app2 = XCUIApplication()
        app2.launchArguments = ["--mode", "merge-shapes", "--spacing", "40", "--gap", "10"]
        app2.launch()
        sleep(1)
        shot("merge-shapes-s40-g10")
        app2.terminate()
    }
}
