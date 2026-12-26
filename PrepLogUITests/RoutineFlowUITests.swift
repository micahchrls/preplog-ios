import XCTest

/// On Thursday 14 January 2027, each test with a saved log of its own.
final class RoutineFlowUITests: XCTestCase {
    private let store = UUID().uuidString

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(failingSaves: Bool = false, largestText: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["PREPLOG_STORE"] = store
        app.launchEnvironment["PREPLOG_NOW"] = "2027-01-14T12:00:00Z"
        if failingSaves { app.launchEnvironment["PREPLOG_FAIL_SAVES"] = "1" }
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "nl_NL"]
        if largestText {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launch()
        return app
    }

    /// The tabs are a bar at the bottom, except on an open iPhone Duo.
    @MainActor
    private func openTab(_ name: String, in app: XCUIApplication) {
        let inBar = app.tabBars.buttons[name]
        (inBar.exists ? inBar : app.buttons[name].firstMatch).tap()
    }

    @MainActor
    private func enter(_ routine: String, in app: XCUIApplication) {
        app.buttons["Paste Routine"].tap()
        let field =
            app.textViews["Your routine"].exists ? app.textViews["Your routine"] : app.textFields["Your routine"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Next"].isEnabled, "nothing to read yet")
        field.tap()
        field.typeText(routine)
    }

    @MainActor
    func testEmptyTodayOffersPasteRoutine() throws {
        let app = launch()
        XCTAssertTrue(app.staticTexts["No routine yet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Paste Routine"].isHittable)
        openTab("Routine", in: app)
        XCTAssertTrue(app.staticTexts["Paste it from Notes or a message, the way you already write it."].exists)
    }

    @MainActor
    func testPasteCheckAndSave() throws {
        let app = launch()
        enter(
            "Monday: Legs\nSquat 3x5 100 kg\nThursday: Back\nPull-up 3x8\nRow, three sets of ten\nAbs if time", in: app)
        app.buttons["Next"].tap()

        let save = app.buttons["Save"]
        XCTAssertTrue(app.staticTexts["Row, three sets of ten"].waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)

        app.buttons["Add Sets and Reps, Row, three sets of ten"].tap()
        rename(to: "Seated row", in: app)
        app.textFields["Sets"].tap()
        app.textFields["Sets"].typeText("3")
        app.textFields["Reps, from"].tap()
        app.textFields["Reps, from"].typeText("10")
        app.buttons["Done"].tap()

        XCTAssertTrue(app.buttons["Leave Out, Abs if time"].waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled, "one line is still open")
        app.buttons["Leave Out, Abs if time"].tap()
        XCTAssertTrue(save.isEnabled)
        save.tap()

        XCTAssertTrue(app.staticTexts["Monday: Legs"].waitForExistence(timeout: 5), "Routine opens after saving")
        XCTAssertTrue(app.staticTexts["Tuesday: rest"].exists)
        checkToday(in: app)

        app.terminate()
        checkToday(in: launch())
    }

    @MainActor
    private func checkToday(in app: XCUIApplication) {
        openTab("Today", in: app)
        XCTAssertTrue(app.staticTexts["Back"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Thursday 14 January"].exists)
        let rows = app.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH '0 of 3 sets'"))
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["Pull-up, 3 sets of 8, no weight yet, 0 of 3 sets"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["Seated row, 3 sets of 10, no weight yet, 0 of 3 sets"].exists)
    }

    /// Renaming a line to an exercise that is already there must not change that exercise.
    @MainActor
    func testFixingALineIntoAnExerciseThatIsAlreadyThere() throws {
        let app = launch()
        enter("Monday: Back\nPull-up 3x8\nAssisted, three sets of ten", in: app)
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Add Sets and Reps, Assisted, three sets of ten"].waitForExistence(timeout: 5))
        app.buttons["Add Sets and Reps, Assisted, three sets of ten"].tap()
        let type = app.buttons["Weight type"]
        XCTAssertTrue(type.waitForExistence(timeout: 5))
        XCTAssertEqual(type.value as? String, "Barbell/machine")
        rename(to: "Pull-up", in: app)
        XCTAssertEqual(type.value as? String, "Bodyweight")

        app.textFields["Sets"].tap()
        app.textFields["Sets"].typeText("3")
        app.textFields["Reps, from"].tap()
        app.textFields["Reps, from"].typeText("10")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["Already in this day."].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.buttons["Leave Out, Pull-up"].tap()
        XCTAssertTrue(app.buttons["Save"].isEnabled)

        // And a line that was read can be corrected too.
        app.buttons["Pull-up, 3 sets of 8, no weight yet"].tap()
        XCTAssertTrue(app.navigationBars["Exercise"].waitForExistence(timeout: 5))
        app.buttons["More reps, from"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Pull-up, 3 sets of 9, no weight yet"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func rename(to name: String, in app: XCUIApplication) {
        let field = app.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        // At the end of the text, so that delete has something to delete.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.8)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 40) + name)
    }

    @MainActor
    func testAFailedSaveKeepsTheRoutine() throws {
        let app = launch(failingSaves: true)
        enter("Thursday: Back\nPull-up 3x8", in: app)
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Save"].waitForExistence(timeout: 5))
        app.buttons["Save"].tap()

        let alert = app.alerts["Couldn’t Save Your Routine"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["OK"].tap()
        XCTAssertTrue(app.buttons["Save"].isEnabled, "still on Check Routine, ready to try again")
        XCTAssertTrue(app.staticTexts["Thursday: Back"].exists)
    }

    @MainActor
    func testLeavingAsksFirst() throws {
        let app = launch()
        enter("Monday: Legs", in: app)
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Your changes haven’t been saved."].waitForExistence(timeout: 5))
        app.buttons["Discard Changes"].tap()
        XCTAssertTrue(app.staticTexts["No routine yet"].waitForExistence(timeout: 5))
    }

    /// Tap areas, missing labels and text that is cut off, on every screen.
    ///
    /// Two of Apple's checks are left out because they report false alarms here. Contrast is measured from the
    /// screen, where iOS blurs text under its bars: ContrastTests calculates it instead. Text size also reports texts
    /// that do grow: look at the next test's pictures.
    @MainActor
    func testEveryScreenPassesApplesAccessibilityAudit() throws {
        continueAfterFailure = true
        let app = launch()
        try walkThroughEveryScreen(in: app) { screen in
            try app.performAccessibilityAudit(for: .all.subtracting([.dynamicType, .contrast])) { issue in
                // The labels next to Fix Line's fields are hidden from VoiceOver: each field says its own name.
                if screen.hasPrefix("Fix Line"), issue.auditType == .elementDetection { return true }
                XCTFail("\(screen): \(issue.compactDescription). \(issue.element?.label ?? "no element")")
                return true
            }
        }
    }

    /// R109: every screen scrolls and no action is lost.
    @MainActor
    func testEveryScreenWorksInDarkModeAtTheLargestTextSize() throws {
        // A new simulator reports "unspecified" here, and setting that back would leave it dark.
        let wasDark = XCUIDevice.shared.appearance == .dark
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = wasDark ? .dark : .light }
        try walkThroughEveryScreen(in: launch(largestText: true)) { _ in }
    }

    /// Visits every screen by tapping what a person would tap, scrolling to it if needed.
    @MainActor
    private func walkThroughEveryScreen(in app: XCUIApplication, check: (String) throws -> Void) throws {
        func visit(_ screen: String) throws {
            let picture = XCTAttachment(screenshot: app.screenshot())
            picture.name = screen
            picture.lifetime = .keepAlways
            add(picture)
            try check(screen)
        }
        func tap(_ label: String) {
            // A menu's label ends with its choice, such as "Main muscle of Squat, Quads".
            let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
            _ = button.waitForExistence(timeout: 2)
            for _ in 0..<12 where !(button.exists && button.isHittable) { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(button.isHittable, "\(label) can't be reached")
            button.tap()
        }

        XCTAssertTrue(app.staticTexts["No routine yet"].waitForExistence(timeout: 5))
        try visit("Today, no routine")
        openTab("Routine", in: app)
        try visit("Routine, no routine")
        tap("Paste Routine")
        let field =
            app.textViews["Your routine"].exists ? app.textViews["Your routine"] : app.textFields["Your routine"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        try visit("Paste Routine")
        field.tap()
        field.typeText("Monday: Legs\nSquat 3x5 100 kg\nThursday: Chest and back\nZorg 4x8-12 -20 kg\nAbs")
        tap("Next")
        XCTAssertTrue(app.staticTexts["Fix Before Saving"].waitForExistence(timeout: 5))
        try visit("Check Routine, unread line")
        tap("Add Sets and Reps, Abs")
        XCTAssertTrue(app.navigationBars["Fix Line"].waitForExistence(timeout: 5))
        try visit("Fix Line")
        for label in ["More sets", "More reps, from", "More starting weight"] { tap(label) }
        app.swipeUp()
        try visit("Fix Line, bottom")
        tap("Done")
        XCTAssertTrue(app.navigationBars["Check Routine"].waitForExistence(timeout: 5))

        // Zorg has no muscle yet, and −20 kg only fits a bodyweight exercise, which the minus already suggested.
        tap("Main muscle of Zorg")
        app.buttons["Chest"].firstMatch.tap()
        try visit("Check Routine, settled")
        XCTAssertTrue(app.buttons["Save"].isEnabled)
        tap("Save")
        XCTAssertTrue(app.staticTexts["Monday: Legs"].waitForExistence(timeout: 5))
        // To the end of the week, because iOS blurs what is under the tab bar.
        for _ in 0..<8 where !app.staticTexts["Sunday: rest"].isHittable { app.swipeUp() }
        app.swipeUp()
        try visit("Routine")
        openTab("Today", in: app)
        XCTAssertTrue(app.staticTexts["Chest and back"].waitForExistence(timeout: 5))
        try visit("Today")
    }
}
