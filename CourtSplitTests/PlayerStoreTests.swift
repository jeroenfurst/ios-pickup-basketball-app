import SwiftData
import XCTest
@testable import CourtSplit

final class PlayerStoreTests: XCTestCase {
    @MainActor
    func testOldStoreKeepsPlayersAndCanSaveNewPositions() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Players.store")
        let playerID = UUID()

        do {
            let config = ModelConfiguration(url: url, cloudKitDatabase: .none)
            let old = try ModelContainer(for: OriginalRoster.Player.self, configurations: config)
            old.mainContext.insert(OriginalRoster.Player(id: playerID, name: "Noa", rating: 4))
            try old.mainContext.save()
        }

        do {
            let store = try openStore(at: url)
            let player = try XCTUnwrap(store.mainContext.fetch(FetchDescriptor<Player>()).first)
            XCTAssertEqual(player.id, playerID)
            XCTAssertEqual(player.name, "Noa")
            XCTAssertEqual(player.rating, 4)
            XCTAssertTrue(player.positions.isEmpty)
            XCTAssertEqual(RosterGroup.roster(from: [player], in: nil).map(\.id), [playerID])
            player.positions = [.pointGuard, .shootingGuard]
            try store.mainContext.save()
        }

        let reopened = try openStore(at: url)
        let player = try XCTUnwrap(reopened.mainContext.fetch(FetchDescriptor<Player>()).first)
        XCTAssertEqual(player.positions, [.pointGuard, .shootingGuard])
    }

    @MainActor
    func testSharedMembershipSurvivesReopeningAndGroupDeletion() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Groups.store")

        do {
            let store = try openStore(at: url)
            let context = store.mainContext
            let shared = Player(name: "Noa")
            let onlyTuesday = Player(name: "Sam")
            onlyTuesday.isInDefaultGroup = false
            let tuesday = RosterGroup(name: "Dinsdag")
            let friday = RosterGroup(name: "Vrijdag")
            context.insert(shared)
            context.insert(onlyTuesday)
            context.insert(tuesday)
            context.insert(friday)
            RosterGroup.setMembership(true, for: shared, in: tuesday)
            RosterGroup.setMembership(true, for: shared, in: tuesday)
            RosterGroup.setMembership(true, for: shared, in: friday)
            RosterGroup.setMembership(true, for: onlyTuesday, in: tuesday)
            try context.save()
        }

        let store = try openStore(at: url)
        let context = store.mainContext
        let players = try context.fetch(FetchDescriptor<Player>(sortBy: [SortDescriptor(\Player.name)]))
        let groups = try context.fetch(FetchDescriptor<RosterGroup>())
        let tuesday = try XCTUnwrap(groups.first { $0.name == "Dinsdag" })
        let friday = try XCTUnwrap(groups.first { $0.name == "Vrijdag" })
        let shared = try XCTUnwrap(players.first { $0.name == "Noa" })
        XCTAssertEqual(tuesday.players.count, 2)
        XCTAssertEqual(RosterGroup.roster(from: players, in: tuesday).map(\.name), ["Noa", "Sam"])
        XCTAssertEqual(RosterGroup.roster(from: players, in: friday).map(\.name), ["Noa"])
        XCTAssertEqual(RosterGroup.roster(from: players, in: nil).map(\.name), ["Noa"])

        shared.name = "Noa Nieuw"
        RosterGroup.setMembership(false, for: shared, in: tuesday)
        try context.save()
        XCTAssertEqual(RosterGroup.roster(from: players, in: tuesday).map(\.name), ["Sam"])
        XCTAssertEqual(RosterGroup.roster(from: players, in: friday).map(\.name), ["Noa Nieuw"])

        context.delete(tuesday)
        try context.save()
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Player>()), 2)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<RosterGroup>()), 1)

        context.delete(shared)
        try context.save()
        XCTAssertTrue(friday.players.isEmpty)
    }

    @MainActor
    func testVersion030StoreKeepsGroupsAndAcceptsEvenings() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("Released.store")
        let playerID = UUID()

        do {
            let config = ModelConfiguration(url: url, cloudKitDatabase: .none)
            let old = try ModelContainer(
                for: ReleasedRoster.Player.self, ReleasedRoster.RosterGroup.self, configurations: config
            )
            let player = ReleasedRoster.Player(id: playerID, name: "Noa", rating: 4, positionCodes: "PG,SG")
            let group = ReleasedRoster.RosterGroup(name: "Dinsdag")
            old.mainContext.insert(player)
            old.mainContext.insert(group)
            group.players.append(player)
            try old.mainContext.save()
        }

        do {
            let store = try openStore(at: url)
            let player = try XCTUnwrap(store.mainContext.fetch(FetchDescriptor<Player>()).first)
            let group = try XCTUnwrap(store.mainContext.fetch(FetchDescriptor<RosterGroup>()).first)
            XCTAssertEqual(player.id, playerID)
            XCTAssertEqual(player.level, SkillLevel(halfPoints: 8))
            XCTAssertEqual(player.positions, [.pointGuard, .shootingGuard])
            XCTAssertEqual(group.players.map(\.id), [playerID])
            let other = PlayerSnapshot(id: UUID(), name: "Sam", rating: nil)
            try EveningJournal(context: store.mainContext)
                .start([[player.snapshot], [other]], group: group, at: Date(timeIntervalSince1970: 1))
        }

        let reopened = try openStore(at: url)
        let evening = try XCTUnwrap(reopened.mainContext.fetch(FetchDescriptor<PlayedEvening>()).first)
        XCTAssertEqual(evening.groupName, "Dinsdag")
        XCTAssertEqual(evening.snapshots.map { $0.map(\.name) }, [["Noa"], ["Sam"]])
    }

    func testOnlyUneditedLegacyExamplesAreHidden() throws {
        let id = try XCTUnwrap(UUID(uuidString: "A7C917C1-970E-4C6C-A5C1-675E2891B900"))
        let oldExample = Player(id: id, name: "Ari Voorbeeld", rating: 2)
        XCTAssertFalse(oldExample.belongsToRoster)

        oldExample.name = "Ari"
        XCTAssertTrue(oldExample.belongsToRoster)
        XCTAssertTrue(Player(name: "Ari Voorbeeld", rating: 2).belongsToRoster)
    }

    private func openStore(at url: URL) throws -> ModelContainer {
        let config = ModelConfiguration(url: url, cloudKitDatabase: .none)
        return try ModelContainer(for: Player.self, RosterGroup.self, PlayedEvening.self, configurations: config)
    }
}

/// Het opslagmodel van v0.3.0.
private enum ReleasedRoster {
    @Model
    final class Player {
        @Attribute(.unique) var id: UUID
        var name: String
        var rating: Int?
        private var positionCodes: String? = nil
        var isInDefaultGroup: Bool? = nil
        var groups: [RosterGroup]? = nil

        init(id: UUID, name: String, rating: Int?, positionCodes: String?) {
            self.id = id
            self.name = name
            self.rating = rating
            self.positionCodes = positionCodes
        }
    }

    @Model
    final class RosterGroup {
        @Attribute(.unique) var id: UUID
        var name: String
        @Relationship(deleteRule: .nullify, inverse: \Player.groups)
        var players: [Player] = []

        init(name: String) {
            id = UUID()
            self.name = name
        }
    }
}

private enum OriginalRoster {
    @Model
    final class Player {
        @Attribute(.unique) var id: UUID
        var name: String
        var rating: Int?

        init(id: UUID, name: String, rating: Int?) {
            self.id = id
            self.name = name
            self.rating = rating
        }
    }
}
