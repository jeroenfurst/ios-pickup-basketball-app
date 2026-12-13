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
            player.positions = [.pointGuard, .shootingGuard]
            try store.mainContext.save()
        }

        let reopened = try openStore(at: url)
        let player = try XCTUnwrap(reopened.mainContext.fetch(FetchDescriptor<Player>()).first)
        XCTAssertEqual(player.positions, [.pointGuard, .shootingGuard])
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
        return try ModelContainer(for: Player.self, configurations: config)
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
