import XCTest

final class CourtSplitFlowTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAddPlayersRelaunchSearchSplitAndSwap() {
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

        let bulkSelection = app.buttons["bulk-selection"]
        bulkSelection.tap()
        app.buttons["Selecteer iedereen"].tap()
        XCTAssertFalse(makeTeams.isEnabled, "Vier spelers zijn te weinig bij het standaardminimum van vier per team.")
        app.buttons["minimum-team-size"].tap()
        app.buttons["2 spelers"].tap()
        XCTAssertTrue(makeTeams.isEnabled)
        makeTeams.tap()

        let enableSwap = app.buttons["toggle-swap"]
        XCTAssertTrue(enableSwap.waitForExistence(timeout: 5))
        enableSwap.tap()
        let first = names.first { app.buttons["swap-team-1-\($0)"].exists }
        let second = names.first { app.buttons["swap-team-2-\($0)"].exists }
        guard let first, let second else { return XCTFail("Geen twee wisselbare spelers gevonden.") }
        app.buttons["swap-team-1-\(first)"].tap()
        app.buttons["swap-team-2-\(second)"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["team-2-\(first)"].firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["team-1-\(second)"].firstMatch.exists)

        let done = app.buttons["Gereed"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()
        makeTeams.tap()
        XCTAssertTrue(app.descendants(matching: .any)["team-2-\(first)"].firstMatch.waitForExistence(timeout: 5))
        done.tap()
        bulkSelection.tap()
        app.buttons["Deselecteer iedereen"].tap()
        XCTAssertTrue(app.staticTexts["De vorige indeling is vervallen."].exists)
        XCTAssertFalse(makeTeams.isEnabled)

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.exists)
        search.tap()
        search.typeText("Cato")
        XCTAssertTrue(app.buttons["attendance-Cato Test"].exists)
        XCTAssertFalse(app.buttons["attendance-Bo Test"].exists)

        app.terminate()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_GB"]
        app.launch()

        XCTAssertTrue(makeTeams.waitForExistence(timeout: 10))
        XCTAssertEqual(makeTeams.label, "Make teams")
        XCTAssertEqual(app.staticTexts["minimum-required"].label, "Select at least 8 players for 2 teams.")
        XCTAssertTrue(app.buttons["attendance-Ari Test"].exists)
    }
}
