import XCTest

/// On Thursday 14 January 2027, with a routine that is already there, so nothing has to be typed first.
final class LogFlowUITests: XCTestCase {
    private let store = UUID().uuidString

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(failingSaves: Bool = false, largestText: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["PREPLOG_STORE"] = store
        app.launchEnvironment["PREPLOG_NOW"] = "2027-01-14T12:00:00Z"
        app.launchEnvironment["PREPLOG_ROUTINE"] = "Thursday: Chest and back\nBench press 3x10 80 kg\nPull-up 2x8"
        if failingSaves { app.launchEnvironment["PREPLOG_FAIL_SAVES"] = "1" }
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "nl_NL"]
        // The app keeps the unit of its first launch, which was in pounds if the simulator's region is the US.
        app.launchArguments += ["-mainUnit", "kg"]
        if largestText {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launch()
        return app
    }

    /// With the same two checks left out as in RoutineFlowUITests. At the largest text size, "text clipped" reports texts
    /// that show in full: look at the next test's pictures.
    @MainActor
    private func audit(_ screen: String, in app: XCUIApplication) throws {
        try app.performAccessibilityAudit(for: .all.subtracting([.dynamicType, .contrast])) { issue in
            // The units under the numbers are hidden from VoiceOver: each field says its own.
            if screen == "Log form", issue.auditType == .elementDetection { return true }
            XCTFail("\(screen): \(issue.compactDescription). \(issue.element?.label ?? "no element")")
            return true
        }
    }

    /// R16, R48, R108: the smallest version that works at the gym. The double tap must not save the sets twice.
    @MainActor
    func testLogTwoOfThreeAndFindThemAfterAForceQuit() throws {
        var app = launch()
        let bench = app.buttons["Bench press, 3 sets of 10 at 80 kg, 0 of 3 sets"]
        XCTAssertTrue(bench.waitForExistence(timeout: 5))
        bench.tap()
        XCTAssertTrue(app.buttons["Set 3, options"].waitForExistence(timeout: 5))
        app.buttons["Set 3, options"].tap()
        app.buttons["Delete Set"].tap()
        XCTAssertTrue(app.buttons["Set 3, options"].waitForNonExistence(timeout: 5))
        app.buttons["Save"].doubleTap()

        let twoOfThree = "Bench press, 2 sets of 10 at 80 kg, 2 of 3 sets"
        XCTAssertTrue(app.buttons[twoOfThree].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["2 of 5 sets"].exists)
        try audit("Today, started", in: app)
        app.buttons["Pull-up, 2 sets of 8, no weight yet, 0 of 2 sets"].tap()
        XCTAssertTrue(app.buttons["Added"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save"].isEnabled, "nothing is chosen for an unknown weight")
        app.buttons["Added"].tap()
        try audit("Log form", in: app)
        // The first weight fills the other sets. Coming back to it later corrects only that one (R57).
        let weight = app.textFields["Set 1 weight, kg"]
        weight.tap()
        weight.typeText("5")
        XCTAssertEqual(app.textFields["Set 2 weight, kg"].value as? String, "5")
        app.textFields["Set 1 reps"].tap()
        weight.tap()
        weight.typeText("5")
        XCTAssertEqual(weight.value as? String, "55")
        XCTAssertEqual(app.textFields["Set 2 weight, kg"].value as? String, "5")

        app.terminate()
        app = launch(failingSaves: true)
        XCTAssertTrue(app.buttons[twoOfThree].waitForExistence(timeout: 5))
        app.buttons[twoOfThree].tap()
        XCTAssertTrue(app.buttons["More set 3 weight"].waitForExistence(timeout: 5))
        app.buttons["More set 3 weight"].tap()
        app.buttons["Save"].tap()

        let alert = app.alerts["Couldn’t Save Your Log"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["OK"].tap()
        XCTAssertEqual(app.textFields["Set 3 weight, kg"].value as? String, "82,5", "what was entered is still there")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons[twoOfThree].waitForExistence(timeout: 5))
    }

    /// R109: the form scrolls and no action is lost.
    @MainActor
    func testTheLogFormAtTheLargestTextSizeInDarkMode() throws {
        let wasDark = XCUIDevice.shared.appearance == .dark
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = wasDark ? .dark : .light }
        let app = launch(largestText: true)
        func picture(_ screen: String) {
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = screen
            picture.lifetime = .keepAlways
            add(picture)
        }
        func tap(_ label: String) {
            let button = app.buttons[label].firstMatch
            _ = button.waitForExistence(timeout: 2)
            for _ in 0..<12 where !(button.exists && button.isHittable) { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(button.isHittable, "\(label) can't be reached")
            button.tap()
        }

        tap("Pull-up, 2 sets of 8, no weight yet, 0 of 2 sets")
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save"].isEnabled, "nothing is chosen for an unknown weight")
        tap("Assisted")
        picture("Log form")
        tap("More set 1 weight")
        picture("Log form, sets")
        tap("Add Set")
        XCTAssertTrue(app.buttons["Save"].isEnabled)
        tap("Save")
        let done = app.buttons["Pull-up, done, 3 sets of 8 with 2,5 kg of assistance, 2 of 2 sets"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertFalse(done.isSelected, "iOS reads a check mark symbol as “selected”")
        picture("Today, one exercise done")
    }
}
