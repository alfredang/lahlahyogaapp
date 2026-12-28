import XCTest

final class AppUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ env: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment = env
        app.launch()
        return app
    }

    func testPoseDemoStepsAndControls() {
        let app = launch()
        let tree = app.buttons["pose-tree"]
        let search = app.textFields["Search poses"]
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap(); search.typeText("Tree\n")
        XCTAssertTrue(tree.waitForExistence(timeout: 5)); tree.tap()
        XCTAssertTrue(app.buttons["step-3"].waitForExistence(timeout: 5))
        app.buttons["Pause demo"].tap()
        XCTAssertTrue(app.buttons["Play demo"].waitForExistence(timeout: 3))
        app.buttons["step-3"].tap()
        app.buttons["Other side"].tap()
        XCTAssertTrue(app.buttons["Other side"].isSelected)
        app.buttons["Slow motion"].tap()
        XCTAssertTrue(app.buttons["Slow motion"].isSelected)
    }

    func testFilterByPicture() {
        let app = launch()
        XCTAssertTrue(app.buttons["Seated"].waitForExistence(timeout: 10))
        app.buttons["Seated"].tap()
        XCTAssertTrue(app.buttons["pose-boat"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["pose-mountain"].exists)
    }

    func testSessionRunsToTheEnd() {
        let app = launch(["UI_TAB": "1"])
        XCTAssertTrue(app.buttons["flow-balance"].waitForExistence(timeout: 10))
        app.buttons["flow-balance"].tap()
        app.buttons["start-session"].tap()
        let time = app.staticTexts["remaining"]
        XCTAssertTrue(time.waitForExistence(timeout: 5))
        let before = time.label
        sleep(3)
        XCTAssertNotEqual(before, time.label, "the countdown runs")
        for _ in 0..<10 { app.buttons["Next pose"].tap() }
        XCTAssertTrue(app.staticTexts["Session complete"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["start-session"].waitForExistence(timeout: 5))
    }

    func testAboutLinksAndTheme() {
        let app = launch(["UI_TAB": "3"])
        XCTAssertTrue(app.buttons["Dark"].waitForExistence(timeout: 10))
        app.buttons["Dark"].tap(); app.buttons["Light"].tap()
        app.swipeUp()
        for title in ["Privacy Policy", "Terms of Use"] {
            XCTAssertTrue(app.descendants(matching: .any)[title].firstMatch.exists, title)
        }
    }
}
