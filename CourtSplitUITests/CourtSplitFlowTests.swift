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

        XCTAssertTrue(app.buttons["Naar spelers"].waitForExistence(timeout: 20))
        app.buttons["Naar spelers"].tap()
        let names = ["Ari Test", "Bo Test", "Cato Test", "Devi Test"]
        for name in names {
            addPlayer(name, to: app)
        }

        app.terminate()
        app.launch()

        let makeTeams = app.buttons["make-teams"]
        XCTAssertTrue(makeTeams.waitForExistence(timeout: 20))

        let bulkSelection = app.buttons["bulk-selection"]
        bulkSelection.tap()
        app.buttons["Selecteer iedereen"].tap()
        XCTAssertFalse(makeTeams.isEnabled, "Vier spelers zijn te weinig bij het standaardminimum van vier per team.")
        app.buttons["minimum-team-size"].tap()
        app.buttons["2 spelers"].tap()
        XCTAssertTrue(makeTeams.isEnabled)
        makeTeams.tap()

        let enableSwap = app.buttons["toggle-swap"]
        XCTAssertTrue(enableSwap.waitForExistence(timeout: 20))
        enableSwap.tap()
        let first = names.first { app.buttons["swap-team-1-\($0)"].exists }
        let second = names.first { app.buttons["swap-team-2-\($0)"].exists }
        guard let first, let second else { return XCTFail("Geen twee wisselbare spelers gevonden.") }
        app.buttons["swap-team-1-\(first)"].tap()
        app.buttons["swap-team-2-\(second)"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["team-2-\(first)"].firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["team-1-\(second)"].firstMatch.exists)

        let done = app.buttons["Gereed"]
        XCTAssertTrue(done.waitForExistence(timeout: 20))
        done.tap()
        makeTeams.tap()
        XCTAssertTrue(app.descendants(matching: .any)["team-2-\(first)"].firstMatch.waitForExistence(timeout: 20))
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

        XCTAssertTrue(makeTeams.waitForExistence(timeout: 20))
        XCTAssertEqual(makeTeams.label, "Make teams")
        XCTAssertEqual(app.staticTexts["minimum-required"].label, "Select at least 8 players for 2 teams.")
        XCTAssertTrue(app.buttons["attendance-Ari Test"].exists)
    }

    func testAddingAGroupOpensPremiumForFreeUsers() {
        let app = launchGroupTest(premium: false)
        defer { app.terminate() }
        openTab("Groepen", showing: app.buttons["add-group"], in: app)
        app.buttons["add-group"].tap()
        XCTAssertTrue(app.buttons["Aankoop herstellen"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.textFields["group-name"].exists)
    }

    func testPremiumGroupsSharePlayersAndLimitAttendanceToTheActiveGroup() {
        let app = launchGroupTest(premium: true, players: ["Noa", "Sam"])
        defer { app.terminate() }
        openTab("Groepen", showing: app.buttons["add-group"], in: app)
        addGroup("Dinsdag", to: app)
        openTab("Spelers", showing: app.buttons["link-players"], in: app)
        linkPlayer("Noa", in: app)
        relaunch(app)
        openTab("Spelers", showing: app.buttons["add-player"], in: app)
        addPlayer("Ari", to: app)
        relaunch(app)
        XCTAssertTrue(app.buttons["attendance-Noa"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["attendance-Ari"].exists)
        XCTAssertFalse(app.buttons["attendance-Sam"].exists)
        app.buttons["attendance-Noa"].tap()

        openTab("Groepen", showing: app.buttons["add-group"], in: app)
        addGroup("Vrijdag", to: app)
        openTab("Spelers", showing: app.buttons["link-players"], in: app)
        linkPlayer("Noa", in: app)
        openTab("Indelen", showing: app.buttons["attendance-Noa"], in: app)
        XCTAssertEqual(app.buttons["attendance-Noa"].value as? String, "Afwezig")
        XCTAssertFalse(app.buttons["attendance-Ari"].exists)

        relaunch(app)
        XCTAssertTrue(app.buttons["attendance-Noa"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["attendance-Sam"].exists)

        openTab("Groepen", showing: app.buttons["default-group"], in: app)
        app.buttons["default-group"].tap()
        openTab("Indelen", showing: app.buttons["attendance-Sam"], in: app)
        XCTAssertTrue(app.buttons["attendance-Noa"].exists)
        XCTAssertFalse(app.buttons["attendance-Ari"].exists)
    }

    func testStartingAnEveningOpensPremiumForFreeUsers() {
        let app = launchGroupTest(premium: false, players: ["Ari Test", "Bo Test", "Cato Test", "Devi Test"])
        defer { app.terminate() }
        makeTwoTeams(in: app)
        app.buttons["start-evening"].tap()
        XCTAssertTrue(app.buttons["Aankoop herstellen"].waitForExistence(timeout: 20))
    }

    func testPremiumEveningReviewAndUndo() {
        let names = ["Ari Test", "Bo Test", "Cato Test", "Devi Test"]
        let app = launchGroupTest(premium: true, players: names)
        defer { app.terminate() }
        makeTwoTeams(in: app)
        app.buttons["start-evening"].tap()
        XCTAssertTrue(app.buttons["show-evening"].waitForExistence(timeout: 20))

        app.buttons["make-teams"].tap()
        XCTAssertTrue(app.buttons["start-evening"].waitForExistence(timeout: 20))
        app.buttons["start-evening"].tap()
        XCTAssertTrue(app.buttons["Eerst terugblikken"].waitForExistence(timeout: 20))
        app.buttons["Eerst terugblikken"].tap()
        XCTAssertTrue(app.buttons["skip-review"].waitForExistence(timeout: 20), app.debugDescription)
        app.buttons["Sluit"].tap()
        XCTAssertTrue(app.buttons["show-evening"].waitForExistence(timeout: 20))

        relaunch(app)
        XCTAssertTrue(app.buttons["review-evening"].waitForExistence(timeout: 20))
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
        XCTAssertTrue(save.waitForExistence(timeout: 20))
        XCTAssertFalse(save.isEnabled)
        app.buttons["verdict-balanced"].tap()
        let stronger = app.buttons["stronger-Ari Test"]
        scroll(to: stronger, above: save, in: app)
        stronger.tap()
        XCTAssertTrue(stronger.isSelected, app.debugDescription)
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(app.buttons["review-evening"].waitForNonExistence(timeout: 20))

        relaunch(app)
        XCTAssertFalse(app.buttons["review-evening"].exists)
        let ari = app.buttons["roster-Ari Test"]
        openTab("Spelers", showing: ari, in: app)
        XCTAssertTrue(ari.label.contains("3½ · Tussen gemiddeld en gevorderd"), ari.label)

        openTab("Groepen", showing: app.buttons["evening-history"], in: app)
        app.buttons["evening-history"].tap()
        let evening = app.buttons["history-evening"].firstMatch
        XCTAssertTrue(evening.waitForExistence(timeout: 20), app.debugDescription)
        evening.tap()
        let undo = app.buttons["undo-level-Ari Test"]
        XCTAssertTrue(undo.waitForExistence(timeout: 20), app.debugDescription)
        undo.tap()
        XCTAssertTrue(app.staticTexts["Ongedaan gemaakt"].waitForExistence(timeout: 20))

        openTab("Spelers", showing: ari, in: app)
        XCTAssertFalse(ari.label.contains("3½"), ari.label)
    }

    /// Scrolt tot het element vrij boven de knoppenbalk staat. `isHittable` ziet die overlap niet.
    private func scroll(to element: XCUIElement, above bar: XCUIElement, in app: XCUIApplication) {
        func isClear() -> Bool { element.exists && element.isHittable && element.frame.maxY < bar.frame.minY - 8 }
        for _ in 0..<5 where !isClear() { app.swipeUp() }
        XCTAssertTrue(isClear(), app.debugDescription)
    }

    /// Alleen voor `store-screenshots.yml`, dat `TEST_RUNNER_COURT_SPLIT_CAPTURE` zet.
    func testCaptureStoreScreenshots() throws {
        guard let language = ProcessInfo.processInfo.environment["COURT_SPLIT_CAPTURE"] else {
            throw XCTSkip("Alleen voor de App Store-screenshots.")
        }
        let isDutch = language == "nl"
        let app = XCUIApplication()
        app.launchEnvironment["COURT_SPLIT_TEST_STORE"] = UUID().uuidString
        app.launchEnvironment["COURT_SPLIT_TEST_PREMIUM"] = "1"
        app.launchEnvironment["COURT_SPLIT_SAMPLE_DATA"] = "1"
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", isDutch ? "nl_NL" : "en_GB"]
        app.launch()
        defer { app.terminate() }

        let review = app.buttons["review-evening"]
        XCTAssertTrue(review.waitForExistence(timeout: 60), app.debugDescription)
        app.buttons["bulk-selection"].tap()
        app.buttons[isDutch ? "Selecteer iedereen" : "Select everyone"].tap()
        capture("01-split")
        app.buttons["make-teams"].tap()
        XCTAssertTrue(app.buttons["start-evening"].waitForExistence(timeout: 20), app.debugDescription)
        capture("02-teams")
        app.buttons[isDutch ? "Gereed" : "Done"].tap()

        XCTAssertTrue(review.waitForExistence(timeout: 20))
        review.tap()
        let save = app.buttons["save-review"]
        XCTAssertTrue(save.waitForExistence(timeout: 20), app.debugDescription)
        app.buttons["verdict-team-1"].tap()
        let stronger = app.buttons["stronger-Ari Visser"]
        if stronger.exists, stronger.frame.maxY < save.frame.minY - 8 { stronger.tap() }
        capture("03-review")
        let accept = app.buttons["accept-Sam Meijer"]
        for _ in 0..<8 where !(accept.exists && accept.frame.maxY < save.frame.minY - 8) { app.swipeUp() }
        XCTAssertTrue(accept.exists, app.debugDescription)
        accept.tap()
        capture("04-suggestion")

        // Een nieuwe start houdt een trage simulator bruikbaar. De voorbeelddata staan er al.
        app.terminate()
        app.launch()
        XCTAssertTrue(review.waitForExistence(timeout: 60), app.debugDescription)
        app.tabBars.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.buttons["roster-Ari Visser"].waitForExistence(timeout: 20), app.debugDescription)
        capture("05-players")
        app.tabBars.buttons.element(boundBy: 2).tap()
        let history = app.buttons["evening-history"]
        XCTAssertTrue(history.waitForExistence(timeout: 20), app.debugDescription)
        capture("06-groups")
        history.tap()
        let evening = app.buttons["history-evening"].firstMatch
        XCTAssertTrue(evening.waitForExistence(timeout: 20), app.debugDescription)
        evening.tap()
        XCTAssertTrue(app.buttons["undo-level-Noa van Dijk"].waitForExistence(timeout: 20), app.debugDescription)
        capture("07-history")
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func makeTwoTeams(in app: XCUIApplication) {
        app.tabBars.buttons["Spelers"].tap()
        let bulkSelection = app.buttons["bulk-selection"]
        XCTAssertTrue(bulkSelection.waitForExistence(timeout: 20))
        bulkSelection.tap()
        app.buttons["Selecteer iedereen"].tap()
        app.buttons["minimum-team-size"].tap()
        app.buttons["2 spelers"].tap()
        app.buttons["make-teams"].tap()
        XCTAssertTrue(app.buttons["start-evening"].waitForExistence(timeout: 20))
    }

    private func launchGroupTest(premium: Bool, players: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["COURT_SPLIT_TEST_STORE"] = UUID().uuidString
        app.launchEnvironment["COURT_SPLIT_TEST_PREMIUM"] = premium ? "1" : "0"
        app.launchEnvironment["COURT_SPLIT_TEST_PLAYERS"] = players.joined(separator: ",")
        app.launchArguments = ["-AppleLanguages", "(nl)", "-AppleLocale", "nl_NL"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Indelen"].waitForExistence(timeout: 60), app.debugDescription)
        return app
    }

    /// Een nieuwe start controleert de opslag en houdt een trage simulator bruikbaar.
    private func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Indelen"].waitForExistence(timeout: 60), app.debugDescription)
    }

    /// Vlak na de start mist een trage simulator soms een tik op de tabbalk.
    private func openTab(_ name: String, showing element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<3 {
            app.tabBars.buttons[name].tap()
            if element.waitForExistence(timeout: 15) { return }
        }
        XCTFail("Tab \(name) opent niet. \(app.debugDescription)")
    }

    private func addPlayer(_ name: String, to app: XCUIApplication) {
        app.buttons["add-player"].tap()
        let field = app.textFields["player-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        field.typeText(name)
        // Een trage simulator laat soms toetsaanslagen vallen.
        for _ in 0..<2 where field.value as? String != name {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: name.count))
            field.typeText(name)
        }
        XCTAssertEqual(field.value as? String, name)
        app.buttons["save-player"].tap()
        XCTAssertTrue(app.buttons["roster-\(name)"].waitForExistence(timeout: 20), app.debugDescription)
    }

    private func addGroup(_ name: String, to app: XCUIApplication) {
        app.buttons["add-group"].tap()
        let field = app.textFields["group-name"]
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        field.typeText(name)
        app.buttons["save-group"].tap()
        XCTAssertTrue(app.buttons["group-\(name)"].waitForExistence(timeout: 20))
    }

    private func linkPlayer(_ name: String, in app: XCUIApplication) {
        app.buttons["link-players"].tap()
        let member = app.buttons["member-\(name)"]
        XCTAssertTrue(member.waitForExistence(timeout: 20), app.debugDescription)
        member.tap()
        let save = app.buttons["save-membership"]
        XCTAssertTrue(save.isEnabled, app.debugDescription)
        save.tap()
        XCTAssertTrue(app.buttons["roster-\(name)"].waitForExistence(timeout: 20), app.debugDescription)
    }
}
