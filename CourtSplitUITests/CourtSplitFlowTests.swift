import StoreKitTest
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

    func testCaptureReviewScreenshots() throws {
        let store = try SKTestSession(configurationFileNamed: "CourtSplit")
        store.clearTransactions()
        let app = XCUIApplication()
        app.launchEnvironment["COURT_SPLIT_TEST_STORE"] = UUID().uuidString
        app.launchEnvironment["COURT_SPLIT_TEST_PREMIUM"] = "0"
        app.launchEnvironment["COURT_SPLIT_REVIEW_SCREENSHOTS"] = "1"
        app.launchArguments = ["-AppleLanguages", "(nl)", "-AppleLocale", "nl_NL"]
        app.launch()
        defer { app.terminate() }
        app.tabBars.buttons["Groepen"].tap()
        app.buttons["add-group"].tap()
        let purchase = app.buttons["buy-premium"]
        if purchase.waitForExistence(timeout: 20), purchase.label.contains("2,99") {
            capture("04-premium-prijs")
        } else {
            XCTAssertTrue(app.buttons["Aankoop herstellen"].exists, app.debugDescription)
            capture("05-premium")
        }
        app.buttons["Gereed"].tap()
        app.tabBars.buttons["Spelers"].tap()
        XCTAssertTrue(app.buttons["roster-Ari Visser"].waitForExistence(timeout: 10), app.debugDescription)
        capture("01-spelers")
        app.tabBars.buttons["Indelen"].tap()
        app.buttons["bulk-selection"].tap()
        app.buttons["Selecteer iedereen"].tap()
        capture("02-indelen")
        app.buttons["make-teams"].tap()
        XCTAssertTrue(app.buttons["Gereed"].waitForExistence(timeout: 10), app.debugDescription)
        capture("03-teams")
    }

    func testCapturePremiumScreenshots() {
        let app = XCUIApplication()
        app.launchEnvironment["COURT_SPLIT_TEST_STORE"] = UUID().uuidString
        app.launchEnvironment["COURT_SPLIT_TEST_PREMIUM"] = "1"
        app.launchEnvironment["COURT_SPLIT_REVIEW_SCREENSHOTS"] = "1"
        app.launchArguments = ["-AppleLanguages", "(nl)", "-AppleLocale", "nl_NL"]
        app.launch()
        defer { app.terminate() }

        let everyone = ["Ari Visser", "Bo Jansen", "Eva de Wit", "Jules Smit", "Mila Bakker", "Noa van Dijk", "Sam Meijer", "Tess Vos"]
        app.tabBars.buttons["Spelers"].tap()
        XCTAssertTrue(app.buttons["roster-Ari Visser"].waitForExistence(timeout: 10), app.debugDescription)

        app.tabBars.buttons["Groepen"].tap()
        addGroup("Dinsdag", to: app)
        app.tabBars.buttons["Spelers"].tap()
        linkPlayers(["Ari Visser", "Bo Jansen", "Eva de Wit", "Jules Smit", "Mila Bakker"], in: app)

        app.tabBars.buttons["Groepen"].tap()
        addGroup("Vrijdag", to: app)
        capture("06-premium-groepen")

        // A slow simulator can stay busy after the second group; a relaunch keeps the stored groups and settles the app.
        app.terminate()
        app.launchEnvironment["COURT_SPLIT_REVIEW_SCREENSHOTS"] = "0"
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Spelers"].waitForExistence(timeout: 60), app.debugDescription)
        app.tabBars.buttons["Spelers"].tap()
        linkPlayers(everyone, in: app, captureAs: "07-premium-spelers-koppelen")
        capture("08-premium-groepsspelers")

        app.tabBars.buttons["Indelen"].tap()
        XCTAssertTrue(app.buttons["attendance-Ari Visser"].waitForExistence(timeout: 10), app.debugDescription)
        app.buttons["bulk-selection"].tap()
        app.buttons["Selecteer iedereen"].tap()
        let makeTeams = app.buttons["make-teams"]
        XCTAssertTrue(makeTeams.isEnabled, app.debugDescription)
        capture("09-premium-indelen")
        makeTeams.tap()
        XCTAssertTrue(app.buttons["Gereed"].waitForExistence(timeout: 20), app.debugDescription)
        capture("10-premium-teams")
    }

    private func linkPlayers(_ names: [String], in app: XCUIApplication, captureAs screenshot: String? = nil) {
        app.buttons["link-players"].tap()
        XCTAssertTrue(app.buttons["member-\(names[0])"].waitForExistence(timeout: 10), app.debugDescription)
        for name in names {
            app.buttons["member-\(name)"].tap()
        }
        if let screenshot { capture(screenshot) }
        let save = app.buttons["save-membership"]
        XCTAssertTrue(save.isEnabled, app.debugDescription)
        save.tap()
        // The roster is a lazy list: rows below the fold do not exist until they scroll into view.
        XCTAssertTrue(app.buttons["roster-\(names[0])"].waitForExistence(timeout: 10), app.debugDescription)
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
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
