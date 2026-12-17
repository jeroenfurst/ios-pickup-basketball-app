import Foundation
import SwiftData

@Model
final class Player {
    @Attribute(.unique) var id: UUID
    var name: String
    var rating: Int?
    private var positionCodes: String? = nil
    var isInDefaultGroup: Bool? = nil
    var groups: [RosterGroup]? = nil

    init(id: UUID = UUID(), name: String, rating: Int? = nil, positions: Set<BasketballPosition> = []) {
        self.id = id
        self.name = name
        self.rating = rating
        self.positions = positions
    }

    var positions: Set<BasketballPosition> {
        get {
            Set((positionCodes ?? "").split(separator: ",").compactMap {
                BasketballPosition(rawValue: String($0))
            })
        }
        set {
            let codes = BasketballPosition.allCases.filter(newValue.contains).map(\.rawValue)
            positionCodes = codes.isEmpty ? nil : codes.joined(separator: ",")
        }
    }

    var snapshot: PlayerSnapshot {
        PlayerSnapshot(id: id, name: name, rating: rating, positions: positions)
    }

    var belongsToRoster: Bool {
        !LegacyExamplePlayers.contains(snapshot)
    }

    static func matching(_ query: String, in roster: [Player]) -> [Player] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return roster }
        return roster.filter { $0.name.localizedStandardContains(term) }
    }
}
