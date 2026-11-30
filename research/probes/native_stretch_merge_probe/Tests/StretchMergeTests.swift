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

    func testSheetAudit() {
        let cases = [
            "", "large", "inline", "inlineLarge", "subtitle", "bare", "bare+inline",
            "push", "medium", "medium+inline", "subtitle+inline",
        ]
        for options in cases {
            let app = XCUIApplication()
            app.launchArguments = ["--mode", options.isEmpty ? "sheet-audit" : "sheet-audit+\(options)"]
            app.launch()
            sleep(3)
            let name = options.isEmpty ? "default" : options
            shot("sheet-audit-\(name)-rest")
            let window = app.windows.firstMatch
            let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.8))
            let to = window.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.45))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: 600, thenHoldForDuration: 0.1)
            sleep(3)
            shot("sheet-audit-\(name)-scrolled")
            app.terminate()
        }
    }

    func testGlow() {
        for mode in ["glow-dark", "glow-light"] {
            let app = XCUIApplication()
            app.launchArguments = ["--mode", mode]
            app.launch()
            sleep(2)
            let window = app.windows.firstMatch
            func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
                window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
            }
            for id in ["glow44", "glow140", "glow300", "glowTint"] {
                let element = app.descendants(matching: .any)[id].firstMatch
                guard element.waitForExistence(timeout: 3) else { continue }
                let f = element.frame
                point(f.midX, f.midY).press(forDuration: 1.6)
                usleep(900_000)
                point(f.minX + f.width * 0.2, f.midY).press(forDuration: 1.6)
                usleep(900_000)
                point(f.minX + f.width * 0.2, f.midY).press(
                    forDuration: 0.5,
                    thenDragTo: point(f.maxX + 40, f.midY - 30),
                    withVelocity: 90,
                    thenHoldForDuration: 0.8
                )
                usleep(900_000)
            }
            sleep(2)
            app.terminate()
        }
    }

    func testMergeOnset() {
        for gap in [36.0, 30, 26, 23, 21, 19, 17] {
            let app = XCUIApplication()
            app.launchArguments = ["--mode", "merge", "--spacing", "40", "--gap", String(format: "%.0f", gap)]
            app.launch()
            sleep(1)
            shot("onset-g\(String(format: "%.0f", gap))")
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

    func testToolbarMerge() {
        let app = XCUIApplication()
        app.launchArguments = ["--mode", "toolbar-merge"]
        app.launch()
        sleep(2)
        shot("toolbar-rest")

        let window = app.windows.firstMatch
        let plus = app.buttons["tbPlus"]
        if plus.waitForExistence(timeout: 3) {
            let f = plus.frame
            let start = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: f.midX, dy: f.midY))
            let pullLeft = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: f.midX - 50, dy: f.midY))
            start.press(forDuration: 0.6, thenDragTo: pullLeft, withVelocity: 80, thenHoldForDuration: 0.8)
            shot("toolbar-after")
        }
        let share = app.buttons["bbShare"]
        if share.waitForExistence(timeout: 3) {
            let f = share.frame
            let start = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: f.midX, dy: f.midY))
            let pullLeft = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: f.midX - 50, dy: f.midY))
            start.press(forDuration: 0.6, thenDragTo: pullLeft, withVelocity: 80, thenHoldForDuration: 0.8)
        }
        sleep(2)
        app.terminate()
    }

    func testTabStretch() {
        let app = XCUIApplication()
        app.launchArguments = ["--mode", "tab-stretch"]
        app.launch()
        sleep(2)

        let window = app.windows.firstMatch
        let first = app.buttons["First"]
        let third = app.buttons["Third"]
        XCTAssertTrue(first.waitForExistence(timeout: 3))
        XCTAssertTrue(third.waitForExistence(timeout: 3))
        let f1 = first.frame
        let f3 = third.frame
        let isVertical = abs(f3.midY - f1.midY) > abs(f3.midX - f1.midX)
        let start = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: f1.midX, dy: f1.midY))

        if isVertical {
            let pullPastTop = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: f1.midX, dy: max(4, f1.midY - 90)))
            start.press(forDuration: 0.3, thenDragTo: pullPastTop, withVelocity: 120, thenHoldForDuration: 0.6)
            usleep(600_000)

            let pullSide = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: f1.midX - 90, dy: f1.midY))
            start.press(forDuration: 0.3, thenDragTo: pullSide, withVelocity: 120, thenHoldForDuration: 0.6)
            usleep(600_000)

            let end3 = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: f3.midX, dy: min(window.frame.maxY - 4, f3.midY + 90)))
            start.press(forDuration: 0.25, thenDragTo: end3, withVelocity: 220, thenHoldForDuration: 0.6)
        } else {
            let pullPastLeft = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: max(4, f1.midX - 90), dy: f1.midY))
            start.press(forDuration: 0.3, thenDragTo: pullPastLeft, withVelocity: 120, thenHoldForDuration: 0.6)
            usleep(600_000)

            let pullUp = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: f1.midX, dy: f1.midY - 90))
            start.press(forDuration: 0.3, thenDragTo: pullUp, withVelocity: 120, thenHoldForDuration: 0.6)
            usleep(600_000)

            let pullPastRight = window.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: min(window.frame.maxX - 4, f3.midX + 90), dy: f3.midY))
            start.press(forDuration: 0.25, thenDragTo: pullPastRight, withVelocity: 220, thenHoldForDuration: 0.6)
        }
        sleep(2)
        app.terminate()
    }

    func testTabPullSweep() { tabPullSweep(mode: "tab-sweep") }

    func testTabPullSweepFive() { tabPullSweep(mode: "tab-sweep-5") }

    private func tabPullSweep(mode: String) {
        let app = XCUIApplication()
        app.launchArguments = ["--mode", mode]
        app.launch()
        sleep(2)

        let window = app.windows.firstMatch
        let first = app.buttons["First"]
        let second = app.buttons["Second"]
        XCTAssertTrue(first.waitForExistence(timeout: 3))
        let f1 = first.frame
        let f2 = second.frame
        func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
            window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
        }
        let start = point(f1.midX, f1.midY)
        let pulls: [(CGFloat, CGFloat)] = [
            (-30, 0), (-60, 0), (-100, 0), (-130, 0),
            (0, -45), (0, -90), (0, -180), (0, -300),
            (0, 25),
            (-90, -90), (-60, 20),
        ]
        for (dx, dy) in pulls {
            start.press(forDuration: 0.3, thenDragTo: point(f1.midX + dx, f1.midY + dy), withVelocity: 160, thenHoldForDuration: 0.8)
            usleep(700_000)
        }
        start.press(forDuration: 0.3, thenDragTo: point(f2.midX, f2.midY - 120), withVelocity: 160, thenHoldForDuration: 0.8)
        usleep(700_000)
        point(f2.midX, f2.midY).press(forDuration: 0.3, thenDragTo: point(f1.midX, f1.midY), withVelocity: 160, thenHoldForDuration: 0.8)
        sleep(2)
        app.terminate()
    }
}
