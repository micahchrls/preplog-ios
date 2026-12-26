import XCTest

final class PasteRoutineUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Going back to look at the text must not undo what was corrected, but a changed text is read again.
    @MainActor
    func testNextKeepsCorrectionsUntilTheTextChanges() throws {
        let app = XCUIApplication()
        app.launchEnvironment["PREPLOG_STORE"] = UUID().uuidString
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "nl_NL"]
        app.launch()

        app.buttons["Paste Routine"].tap()
        let field =
            app.textViews["Your routine"].exists ? app.textViews["Your routine"] : app.textFields["Your routine"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Monday: Legs\nSquat 3x5\nAbs if time")
        app.buttons["Next"].tap()

        let leaveOut = app.buttons["Leave Out, Abs if time"]
        XCTAssertTrue(leaveOut.waitForExistence(timeout: 5))
        leaveOut.tap()

        let checking = app.navigationBars["Check Routine"]
        let back = checking.buttons["BackButton"]
        back.tap()
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 5))
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Squat, 3 sets of 5, no weight yet"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Abs if time"].exists, "the line that was left out stays out")

        back.tap()
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 5))
        // Below the last line, so typing carries on at the end of the text.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.95)).tap()
        field.typeText("\nCurl 3x10")
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Curl, 3 sets of 10, no weight yet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Abs if time"].exists, "the new text was read from the start")
    }
}
