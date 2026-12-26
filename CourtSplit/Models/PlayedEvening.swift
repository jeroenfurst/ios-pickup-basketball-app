import Foundation
import SwiftData

struct EveningPlayer: Codable, Equatable, Identifiable {
    let id: UUID
    /// Leeg nadat de speler is verwijderd.
    var name: String?
    var halfPoints: Int?
    var positionCodes: [String]
}

struct EveningTeam: Codable, Equatable {
    var players: [EveningPlayer]
    /// Blijft kloppen nadat het niveau van een verwijderde speler is gewist.
    var totalHalfPoints: Int
}

struct EveningAdjustment: Codable, Equatable, Identifiable {
    enum Change: Codable, Equatable {
        case level(old: Int?, new: Int?)
        case positions(old: [String], new: [String])
    }

    let id: UUID
    let playerID: UUID
    let change: Change
    let previousEvidenceStart: Date?
    let fromSuggestion: Bool
    var undoneAt: Date?
}

@Model
final class PlayedEvening {
    @Attribute(.unique) var id: UUID
    var startedAt: Date
    var closedAt: Date? = nil
    var groupID: UUID?
    var groupName: String?
    var teamsData: Data
    private var adjustmentsData: Data? = nil
    /// 0 is gelijkwaardig, een hoger getal is het nummer van het te sterke team.
    private var verdictCode: Int? = nil

    init(teams: [EveningTeam], groupID: UUID?, groupName: String?, startedAt: Date) {
        id = UUID()
        self.startedAt = startedAt
        self.groupID = groupID
        self.groupName = groupName
        teamsData = (try? JSONEncoder().encode(teams)) ?? Data()
    }

    var teams: [EveningTeam] {
        get { (try? JSONDecoder().decode([EveningTeam].self, from: teamsData)) ?? [] }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            teamsData = data
        }
    }

    var adjustments: [EveningAdjustment] {
        get {
            adjustmentsData.flatMap { try? JSONDecoder().decode([EveningAdjustment].self, from: $0) } ?? []
        }
        set { adjustmentsData = try? JSONEncoder().encode(newValue) }
    }

    var verdict: TeamVerdict? {
        get { verdictCode.map { $0 == 0 ? TeamVerdict.balanced : .tooStrong($0 - 1) } }
        set {
            switch newValue {
            case nil: verdictCode = nil
            case .balanced: verdictCode = 0
            case .tooStrong(let index): verdictCode = index + 1
            }
        }
    }

    var isLopsided: Bool {
        let teams = self.teams
        return SuggestionEngine.isLopsided(
            totals: teams.map(\.totalHalfPoints), sizes: teams.map(\.players.count)
        )
    }

    var snapshots: [[PlayerSnapshot]] {
        teams.map { team in
            team.players.map { player in
                PlayerSnapshot(
                    id: player.id,
                    name: player.name ?? String(localized: "Verwijderde speler"),
                    rating: player.halfPoints.map { $0 / 2 },
                    positions: BasketballPosition.positions(from: player.positionCodes),
                    hasHalfLevel: player.halfPoints.map { !$0.isMultiple(of: 2) } ?? false
                )
            }
        }
    }

    var deletedPlayerIDs: Set<UUID> {
        Set(teams.flatMap(\.players).filter { $0.name == nil }.map(\.id))
    }
}
