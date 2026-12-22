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
        defer { app.terminate() }

        XCTAssertTrue(app.buttons["Naar spelers"].waitForExistence(timeout: 5))
        app.buttons["Naar spelers"].tap()
        let names = ["Ari Test", "Bo Test", "Cato Test", "Devi Test"]
        for name in names {
            addPlayer(name, to: app)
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

    func testAddingAGroupOpensPremiumForFreeUsers() {
        let app = launchGroupTest(premium: false)
        defer { app.terminate() }
        app.tabBars.buttons["Groepen"].tap()
        app.buttons["add-group"].tap()
        XCTAssertTrue(app.buttons["Aankoop herstellen"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.textFields["group-name"].exists)
    }

    func testPremiumGroupsSharePlayersAndLimitAttendanceToTheActiveGroup() {
        let app = launchGroupTest(premium: true)
        defer { app.terminate() }
        app.tabBars.buttons["Spelers"].tap()
        addPlayer("Noa", to: app)
        addPlayer("Sam", to: app)

        app.tabBars.buttons["Groepen"].tap()
        addGroup("Dinsdag", to: app)
        app.tabBars.buttons["Spelers"].tap()
        linkPlayer("Noa", in: app)
        addPlayer("Ari", to: app)
        app.tabBars.buttons["Indelen"].tap()
        XCTAssertTrue(app.buttons["attendance-Noa"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["attendance-Ari"].exists)
        XCTAssertFalse(app.buttons["attendance-Sam"].exists)
        app.buttons["attendance-Noa"].tap()

        app.tabBars.buttons["Groepen"].tap()
        addGroup("Vrijdag", to: app)
        app.tabBars.buttons["Spelers"].tap()
        linkPlayer("Noa", in: app)
        app.tabBars.buttons["Indelen"].tap()
        XCTAssertTrue(app.buttons["attendance-Noa"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["attendance-Noa"].value as? String, "Afwezig")
        XCTAssertFalse(app.buttons["attendance-Ari"].exists)

        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["attendance-Noa"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["attendance-Sam"].exists)

        app.tabBars.buttons["Groepen"].tap()
        app.buttons["default-group"].tap()
        app.tabBars.buttons["Indelen"].tap()
        XCTAssertTrue(app.buttons["attendance-Sam"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["attendance-Noa"].exists)
        XCTAssertFalse(app.buttons["attendance-Ari"].exists)
    }

    func testStartingAnEveningOpensPremiumForFreeUsers() {
        let app = launchGroupTest(premium: false)
        defer { app.terminate() }
        makeTwoTeams(["Ari Test", "Bo Test", "Cato Test", "Devi Test"], in: app)
        app.buttons["start-evening"].tap()
        XCTAssertTrue(app.buttons["Aankoop herstellen"].waitForExistence(timeout: 10))
    }

    func testPremiumEveningReviewAndUndo() {
        let app = launchGroupTest(premium: true)
        defer { app.terminate() }
        let names = ["Ari Test", "Bo Test", "Cato Test", "Devi Test"]
        makeTwoTeams(names, in: app)
        app.buttons["start-evening"].tap()
        XCTAssertTrue(app.buttons["show-evening"].waitForExistence(timeout: 10))

        app.buttons["make-teams"].tap()
        XCTAssertTrue(app.buttons["start-evening"].waitForExistence(timeout: 5))
        app.buttons["start-evening"].tap()
        XCTAssertTrue(app.buttons["Eerst terugblikken"].waitForExistence(timeout: 5))
        app.buttons["Eerst terugblikken"].tap()
        XCTAssertTrue(app.buttons["skip-review"].waitForExistence(timeout: 10), app.debugDescription)
        app.buttons["Sluit"].tap()
        XCTAssertTrue(app.buttons["show-evening"].waitForExistence(timeout: 5))

        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["review-evening"].waitForExistence(timeout: 10))
        app.buttons["show-evening"].tap()
        for name in names {
            let isShown = (1...2).contains { team in
                app.descendants(matching: .any)["team-\(team)-\(name)"].firstMatch.waitForExistence(timeout: 3)
            }
            XCTAssertTrue(isShown, name)
        }
        app.buttons["Gereed"].tap()

        app.buttons["review-evening"].tap()
        let save = app.buttons["save-review"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)
        app.buttons["verdict-balanced"].tap()
        let stronger = app.buttons["stronger-Ari Test"]
        scroll(to: stronger, in: app)
        stronger.tap()
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(app.buttons["review-evening"].waitForNonExistence(timeout: 10))

        app.tabBars.buttons["Spelers"].tap()
        let ari = app.buttons["roster-Ari Test"]
        XCTAssertTrue(ari.waitForExistence(timeout: 5))
        XCTAssertTrue(ari.label.contains("3½ · Tussen gemiddeld en gevorderd"), ari.label)

        app.tabBars.buttons["Groepen"].tap()
        app.buttons["evening-history"].tap()
        let evening = app.buttons["history-evening"].firstMatch
        XCTAssertTrue(evening.waitForExistence(timeout: 5), app.debugDescription)
        evening.tap()
        let undo = app.buttons["undo-level-Ari Test"]
        XCTAssertTrue(undo.waitForExistence(timeout: 5), app.debugDescription)
        undo.tap()
        XCTAssertTrue(app.staticTexts["Ongedaan gemaakt"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Spelers"].tap()
        XCTAssertTrue(ari.waitForExistence(timeout: 5))
        XCTAssertFalse(ari.label.contains("3½"), ari.label)
    }

    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<5 where !(element.exists && element.isHittable) { app.swipeUp() }
        XCTAssertTrue(element.exists && element.isHittable, app.debugDescription)
    }

    private func makeTwoTeams(_ names: [String], in app: XCUIApplication) {
        app.tabBars.buttons["Spelers"].tap()
        for name in names { addPlayer(name, to: app) }
        app.tabBars.buttons["Indelen"].tap()
        let bulkSelection = app.buttons["bulk-selection"]
        XCTAssertTrue(bulkSelection.waitForExistence(timeout: 5))
        bulkSelection.tap()
        app.buttons["Selecteer iedereen"].tap()
        app.buttons["minimum-team-size"].tap()
        app.buttons["2 spelers"].tap()
        app.buttons["make-teams"].tap()
        XCTAssertTrue(app.buttons["start-evening"].waitForExistence(timeout: 5))
    }

    private func launchGroupTest(premium: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["COURT_SPLIT_TEST_STORE"] = UUID().uuidString
        app.launchEnvironment["COURT_SPLIT_TEST_PREMIUM"] = premium ? "1" : "0"
        app.launchArguments = ["-AppleLanguages", "(nl)", "-AppleLocale", "nl_NL"]
        app.launch()
        return app
    }

    private func addPlayer(_ name: String, to app: XCUIApplication) {
        app.buttons["add-player"].tap()
        let field = app.textFields["player-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(name)
        XCTAssertEqual(field.value as? String, name)
        app.buttons["save-player"].tap()
        XCTAssertTrue(app.buttons["roster-\(name)"].waitForExistence(timeout: 10), app.debugDescription)
    }

    private func addGroup(_ name: String, to app: XCUIApplication) {
        app.buttons["add-group"].tap()
        let field = app.textFields["group-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(name)
        app.buttons["save-group"].tap()
        XCTAssertTrue(app.buttons["group-\(name)"].waitForExistence(timeout: 5))
    }

    private func linkPlayer(_ name: String, in app: XCUIApplication) {
        app.buttons["link-players"].tap()
        let member = app.buttons["member-\(name)"]
        XCTAssertTrue(member.waitForExistence(timeout: 10), app.debugDescription)
        member.tap()
        let save = app.buttons["save-membership"]
        XCTAssertTrue(save.isEnabled, app.debugDescription)
        save.tap()
        XCTAssertTrue(app.buttons["roster-\(name)"].waitForExistence(timeout: 10), app.debugDescription)
    }
}
