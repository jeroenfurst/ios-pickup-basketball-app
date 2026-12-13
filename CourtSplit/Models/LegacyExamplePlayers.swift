import Foundation

enum LegacyExamplePlayers {
    private static let entries: [(String, Int?)] = [
        ("Ari Voorbeeld", 2), ("Bo Voorbeeld", 5), ("Cato Voorbeeld", nil), ("Devi Voorbeeld", 3),
        ("Eli Voorbeeld", 4), ("Fien Voorbeeld", 3), ("Gio Voorbeeld", 1), ("Hana Voorbeeld", 4)
    ]

    // Hide only the original, untouched sample rows from earlier installations.
    private static let players = entries.enumerated().map { index, entry in
        PlayerSnapshot(
            id: UUID(uuidString: "A7C917C1-970E-4C6C-A5C1-675E2891B90\(index)")!,
            name: entry.0,
            rating: entry.1
        )
    }

    static func contains(_ player: PlayerSnapshot) -> Bool {
        players.contains(player)
    }
}
