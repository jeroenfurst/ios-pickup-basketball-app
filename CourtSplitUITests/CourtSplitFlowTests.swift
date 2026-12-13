import XCTest

final class CourtSplitFlowTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAddPlayersRelaunchSplitAndOpenShareSheet() {
        let app = XCUIApplication()
        app.launchEnvironment["COURT_SPLIT_TEST_STORE"] = UUID().uuidString
        app.launchArguments = ["-AppleLanguages", "(nl)", "-AppleLocale", "nl_NL"]
        app.launch()

        XCTAssertTrue(app.buttons["Naar spelers"].waitForExistence(timeout: 5))
        app.buttons["Naar spelers"].tap()
        let names = ["Ari Test", "Bo Test", "Cato Test", "Devi Test"]
        for name in names {
            app.buttons["add-player"].tap()
            let field = app.textFields["player-name"]
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.tap()
            field.typeText(name)
            XCTAssertEqual(field.value as? String, name)
            app.buttons["save-player"].tap()
            let row = app.buttons["roster-\(name)"]
            XCTAssertTrue(row.waitForExistence(timeout: 10), app.debugDescription)
        }

        app.terminate()
        app.launch()

        let makeTeams = app.buttons["make-teams"]
        XCTAssertTrue(makeTeams.waitForExistence(timeout: 5))
        XCTAssertFalse(makeTeams.isEnabled)
        for name in names {
            app.buttons["attendance-\(name)"].tap()
        }
        XCTAssertTrue(makeTeams.isEnabled)
        makeTeams.tap()

        let share = app.buttons["share-teams"]
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        for name in names {
            XCTAssertTrue(app.staticTexts[name].exists)
        }
        XCTAssertTrue(app.staticTexts["result-team-1"].exists)
        XCTAssertTrue(app.staticTexts["result-team-2"].exists)
        app.buttons["Opnieuw verdelen"].tap()
        share.tap()

        let copy = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ OR label == %@", "Kopieer", "Copy")).firstMatch
        if !copy.waitForExistence(timeout: 5) || !copy.isHittable {
            app.swipeUp()
        }
        XCTAssertTrue(copy.waitForExistence(timeout: 5), app.debugDescription)
        copy.tap()

        let done = app.buttons["Gereed"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()
        app.buttons["attendance-Ari Test"].tap()
        XCTAssertTrue(app.staticTexts["De vorige indeling is vervallen."].exists)
        XCTAssertFalse(makeTeams.isEnabled)
    }
}
