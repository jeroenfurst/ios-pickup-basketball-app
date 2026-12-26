import SwiftData
import XCTest
@testable import CourtSplit

@MainActor
final class EveningJournalTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000)
    private let later = Date(timeIntervalSince1970: 2_000)

    func testStartReplacesOnlyTheOpenEveningOfThatGroup() throws {
        let fixture = try Fixture()
        let tuesday = RosterGroup(name: "Dinsdag")
        fixture.context.insert(tuesday)
        try fixture.journal.start(fixture.teams, group: tuesday, at: start)
        try fixture.journal.start(fixture.teams, group: nil, at: start)
        let replacement = try fixture.journal.start(fixture.teams, group: tuesday, at: later)

        XCTAssertEqual(try fixture.evenings().count, 2)
        XCTAssertEqual(try fixture.journal.openEvening(groupID: tuesday.id)?.id, replacement.id)
        XCTAssertEqual(try fixture.journal.openEvening(groupID: nil)?.startedAt, start)
    }

    func testSwapUpdatesTotalsAndRefusesDeletedPlayers() throws {
        let fixture = try Fixture(ratings: [5, 3, nil, 1])
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        let ids = fixture.players.map(\.id)
        XCTAssertEqual(evening.teams.map(\.totalHalfPoints), [16, 8])

        try fixture.journal.swap(ids[0], with: ids[2], in: evening)
        XCTAssertEqual(evening.teams.map(\.totalHalfPoints), [12, 12])
        XCTAssertEqual(evening.teams.map { $0.players.map(\.id) }, [[ids[2], ids[1]], [ids[0], ids[3]]])

        let swapped = evening.teams
        try fixture.journal.swap(ids[0], with: ids[3], in: evening)
        XCTAssertEqual(evening.teams, swapped)

        try fixture.journal.deletePlayer(fixture.players[0])
        let erased = evening.teams
        try fixture.journal.swap(ids[0], with: ids[1], in: evening)
        XCTAssertEqual(evening.teams, erased)
        XCTAssertEqual(evening.deletedPlayerIDs, [ids[0]])
    }

    func testReviewStepsFromTheCurrentLevel() throws {
        let fixture = try Fixture()
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        let player = fixture.players[0]
        player.setLevel(SkillLevel(halfPoints: 8), at: start)
        try fixture.review(evening, player, .manual(step: 1), at: later)

        XCTAssertEqual(player.level, SkillLevel(halfPoints: 9))
        XCTAssertEqual(evening.adjustments.map(\.change), [.level(old: 8, new: 9)])
        XCTAssertEqual(evening.verdict, .balanced)
        XCTAssertEqual(evening.closedAt, later)
    }

    func testReviewTouchesOnlyTheChosenDuplicateName() throws {
        let fixture = try Fixture()
        fixture.players.forEach { $0.name = "Sam" }
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        try fixture.review(evening, fixture.players[1], .manual(step: -1), at: later)
        XCTAssertEqual(fixture.players.map { $0.snapshot.halfPoints }, [6, 5, 6, 6])
    }

    func testManualUndoRestoresUnknownAndEvidence() throws {
        let fixture = try Fixture(ratings: [nil, 3, 3, 3])
        let player = fixture.players[0]
        let since = Date(timeIntervalSince1970: 500)
        player.evidenceStartsAt = since
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        try fixture.review(evening, player, .manual(step: 1), at: later)
        XCTAssertEqual(player.level, SkillLevel(halfPoints: 7))

        let adjustment = try XCTUnwrap(evening.adjustments.first)
        XCTAssertTrue(try fixture.journal.canUndo(adjustment))
        try fixture.journal.undo(adjustment.id, in: evening, at: later)
        XCTAssertNil(player.level)
        XCTAssertEqual(player.evidenceStartsAt, since)
        XCTAssertEqual(evening.adjustments.first?.undoneAt, later)
    }

    func testUndoRestoresPositions() throws {
        let fixture = try Fixture()
        let player = fixture.players[0]
        player.positions = [.pointGuard]
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        let change = PlayerReview(playerID: player.id, level: nil, positions: [.pointGuard, .center])
        try fixture.journal.review(evening, verdict: nil, players: [change], at: later)
        XCTAssertEqual(player.positions, [.pointGuard, .center])

        try fixture.journal.undo(try XCTUnwrap(evening.adjustments.first).id, in: evening, at: later)
        XCTAssertEqual(player.positions, [.pointGuard])
    }

    func testUndoingASuggestionStartsNewEvidence() throws {
        let fixture = try Fixture()
        let player = fixture.players[0]
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        try fixture.review(evening, player, .acceptSuggestion(step: 1), at: later)
        let undone = Date(timeIntervalSince1970: 3_000)
        try fixture.journal.undo(try XCTUnwrap(evening.adjustments.first).id, in: evening, at: undone)
        XCTAssertEqual(player.level, SkillLevel(halfPoints: 6))
        XCTAssertEqual(player.evidenceStartsAt, undone)
    }

    func testIgnoreRestartsEvidenceWithoutAdjustment() throws {
        let fixture = try Fixture()
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        try fixture.review(evening, fixture.players[0], .ignoreSuggestion, at: later)
        XCTAssertEqual(fixture.players[0].evidenceStartsAt, later)
        XCTAssertEqual(fixture.players[0].level, SkillLevel(halfPoints: 6))
        XCTAssertTrue(evening.adjustments.isEmpty)
    }

    func testCannotUndoAfterALaterChange() throws {
        let fixture = try Fixture()
        let player = fixture.players[0]
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        try fixture.review(evening, player, .manual(step: 1), at: later)
        player.setLevel(SkillLevel(halfPoints: 10), at: later)

        let adjustment = try XCTUnwrap(evening.adjustments.first)
        XCTAssertFalse(try fixture.journal.canUndo(adjustment))
        try fixture.journal.undo(adjustment.id, in: evening, at: later)
        XCTAssertEqual(player.level, SkillLevel(halfPoints: 10))
        XCTAssertNil(evening.adjustments.first?.undoneAt)
    }

    func testDeletingAPlayerErasesTheirDetails() throws {
        let fixture = try Fixture()
        let player = fixture.players[0]
        player.positions = [.center]
        let playerID = player.id
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        try fixture.review(evening, player, .manual(step: 1), at: later)
        try fixture.journal.deletePlayer(player)

        let stored = try XCTUnwrap(evening.teams.flatMap(\.players).first { $0.id == playerID })
        XCTAssertNil(stored.name)
        XCTAssertNil(stored.halfPoints)
        XCTAssertTrue(stored.positionCodes.isEmpty)
        XCTAssertTrue(evening.adjustments.isEmpty)
        XCTAssertEqual(evening.teams.map(\.totalHalfPoints), [12, 12])
        XCTAssertEqual(evening.teams.map(\.players.count), [2, 2])
        XCTAssertEqual(try fixture.journal.evidence(reviewing: nil, verdict: nil).count, 1)
        XCTAssertEqual(try fixture.context.fetchCount(FetchDescriptor<Player>()), 3)
    }

    func testDeletingAGroupClosesItsOpenEvening() throws {
        let fixture = try Fixture()
        let tuesday = RosterGroup(name: "Dinsdag")
        fixture.context.insert(tuesday)
        let evening = try fixture.journal.start(fixture.teams, group: tuesday, at: start)
        try fixture.journal.deleteGroup(tuesday, at: later)

        XCTAssertEqual(evening.closedAt, later)
        XCTAssertNil(evening.verdict)
        XCTAssertEqual(evening.groupName, "Dinsdag")
        XCTAssertEqual(try fixture.context.fetchCount(FetchDescriptor<Player>()), 4)
        XCTAssertEqual(try fixture.context.fetchCount(FetchDescriptor<RosterGroup>()), 0)
    }

    func testSkipAndDeleteLeavePlayersUnchanged() throws {
        let fixture = try Fixture()
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        try fixture.journal.skip(evening, at: later)
        XCTAssertEqual(evening.closedAt, later)
        XCTAssertNil(evening.verdict)
        try fixture.journal.delete(evening)
        XCTAssertTrue(try fixture.evenings().isEmpty)
        XCTAssertEqual(fixture.players.map { $0.snapshot.halfPoints }, [6, 6, 6, 6])
    }

    func testUnreadableTeamsAreEmptyAndIgnored() throws {
        let fixture = try Fixture()
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        try fixture.review(evening, fixture.players[0], .ignoreSuggestion, at: later)
        evening.teamsData = Data("kapot".utf8)
        XCTAssertTrue(evening.teams.isEmpty)
        XCTAssertFalse(evening.isLopsided)
        XCTAssertTrue(try fixture.journal.evidence(reviewing: nil, verdict: nil).isEmpty)
    }

    func testEvidenceUsesTheVerdictBeingChosen() throws {
        let fixture = try Fixture()
        let evening = try fixture.journal.start(fixture.teams, group: nil, at: start)
        XCTAssertTrue(try fixture.journal.evidence(reviewing: nil, verdict: nil).isEmpty)
        let evidence = try fixture.journal.evidence(reviewing: evening, verdict: .tooStrong(1))
        XCTAssertEqual(evidence.map(\.verdict), [.tooStrong(1)])
    }

    func testCardDateUsesTheStartDay() throws {
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/Amsterdam"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let evening = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 21)))
        let text = EveningCard.dateText(for: evening, locale: Locale(identifier: "nl_NL"), timeZone: zone)
        XCTAssertTrue(text.contains("dinsdag 22 december"), text)
    }

    @MainActor
    private struct Fixture {
        let container: ModelContainer
        let players: [Player]

        init(ratings: [Int?] = [3, 3, 3, 3]) throws {
            let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            container = try ModelContainer(
                for: Player.self, RosterGroup.self, PlayedEvening.self, configurations: config
            )
            players = ratings.enumerated().map { Player(name: "Speler \($0.offset + 1)", rating: $0.element) }
            for player in players { container.mainContext.insert(player) }
            try container.mainContext.save()
        }

        var context: ModelContext { container.mainContext }
        var journal: EveningJournal { EveningJournal(context: context) }
        var teams: [[PlayerSnapshot]] {
            let snapshots = players.map(\.snapshot)
            return [Array(snapshots.prefix(2)), Array(snapshots.suffix(2))]
        }

        func evenings() throws -> [PlayedEvening] {
            try context.fetch(FetchDescriptor<PlayedEvening>())
        }

        func review(
            _ evening: PlayedEvening, _ player: Player, _ level: PlayerReview.Level, at date: Date
        ) throws {
            let change = PlayerReview(playerID: player.id, level: level, positions: nil)
            try journal.review(evening, verdict: .balanced, players: [change], at: date)
        }
    }
}
