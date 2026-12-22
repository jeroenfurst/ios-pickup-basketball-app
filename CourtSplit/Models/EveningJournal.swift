import Foundation
import SwiftData

struct PlayerReview {
    enum Level: Equatable {
        case manual(step: Int)
        case acceptSuggestion(step: Int)
        case ignoreSuggestion
    }

    let playerID: UUID
    var level: Level?
    var positions: Set<BasketballPosition>?
}

/// Alle wijzigingen aan speelavonden. Elke bewerking wordt helemaal opgeslagen of helemaal teruggedraaid.
@MainActor
struct EveningJournal {
    let context: ModelContext

    func openEvening(groupID: UUID?) throws -> PlayedEvening? {
        try openEvenings(groupID: groupID).first
    }

    @discardableResult
    func start(_ teams: [[PlayerSnapshot]], group: RosterGroup?, at date: Date) throws -> PlayedEvening {
        let stored = teams.map { team in
            EveningTeam(
                players: team.map { player in
                    EveningPlayer(
                        id: player.id,
                        name: player.name,
                        halfPoints: player.level?.halfPoints,
                        positionCodes: BasketballPosition.codes(player.positions)
                    )
                },
                totalHalfPoints: team.map(\.halfPoints).reduce(0, +)
            )
        }
        let evening = PlayedEvening(teams: stored, groupID: group?.id, groupName: group?.name, startedAt: date)
        try save {
            for previous in try openEvenings(groupID: group?.id) { context.delete(previous) }
            context.insert(evening)
        }
        return evening
    }

    func swap(_ firstID: UUID, with secondID: UUID, in evening: PlayedEvening) throws {
        var teams = evening.teams
        guard evening.closedAt == nil,
              let firstTeam = teams.firstIndex(where: { $0.players.contains { $0.id == firstID } }),
              let secondTeam = teams.firstIndex(where: { $0.players.contains { $0.id == secondID } }),
              firstTeam != secondTeam,
              let firstIndex = teams[firstTeam].players.firstIndex(where: { $0.id == firstID }),
              let secondIndex = teams[secondTeam].players.firstIndex(where: { $0.id == secondID }) else { return }
        let first = teams[firstTeam].players[firstIndex]
        let second = teams[secondTeam].players[secondIndex]
        guard first.name != nil, second.name != nil else { return }

        let difference = (second.halfPoints ?? SkillLevel.unknownHalfPoints)
            - (first.halfPoints ?? SkillLevel.unknownHalfPoints)
        teams[firstTeam].players[firstIndex] = second
        teams[secondTeam].players[secondIndex] = first
        teams[firstTeam].totalHalfPoints += difference
        teams[secondTeam].totalHalfPoints -= difference
        try save { evening.teams = teams }
    }

    func review(
        _ evening: PlayedEvening,
        verdict: TeamVerdict?,
        players reviews: [PlayerReview],
        at date: Date
    ) throws {
        guard evening.closedAt == nil else { return }
        try save {
            var adjustments = evening.adjustments
            for review in reviews {
                guard let player = try fetchPlayer(review.playerID) else { continue }
                if let level = review.level, let adjustment = apply(level, to: player, at: date) {
                    adjustments.append(adjustment)
                }
                if let positions = review.positions, positions != player.positions {
                    adjustments.append(EveningAdjustment(
                        id: UUID(),
                        playerID: player.id,
                        change: .positions(
                            old: BasketballPosition.codes(player.positions),
                            new: BasketballPosition.codes(positions)
                        ),
                        previousEvidenceStart: player.evidenceStartsAt,
                        fromSuggestion: false
                    ))
                    player.positions = positions
                }
            }
            evening.adjustments = adjustments
            evening.verdict = verdict
            evening.closedAt = date
        }
    }

    func skip(_ evening: PlayedEvening, at date: Date) throws {
        guard evening.closedAt == nil else { return }
        try save { evening.closedAt = date }
    }

    func canUndo(_ adjustment: EveningAdjustment) throws -> Bool {
        guard adjustment.undoneAt == nil, let player = try fetchPlayer(adjustment.playerID) else { return false }
        return switch adjustment.change {
        case .level(_, let new): player.level?.halfPoints == new
        case .positions(_, let new): BasketballPosition.codes(player.positions) == new
        }
    }

    func undo(_ adjustmentID: UUID, in evening: PlayedEvening, at date: Date) throws {
        var adjustments = evening.adjustments
        guard let index = adjustments.firstIndex(where: { $0.id == adjustmentID }),
              try canUndo(adjustments[index]),
              let player = try fetchPlayer(adjustments[index].playerID) else { return }
        let adjustment = adjustments[index]
        adjustments[index].undoneAt = date
        try save {
            switch adjustment.change {
            case .level(let old, _):
                player.setLevel(old.flatMap(SkillLevel.init(halfPoints:)), at: date)
                if !adjustment.fromSuggestion { player.evidenceStartsAt = adjustment.previousEvidenceStart }
            case .positions(let old, _):
                player.positions = BasketballPosition.positions(from: old)
            }
            evening.adjustments = adjustments
        }
    }

    func delete(_ evening: PlayedEvening) throws {
        try save { context.delete(evening) }
    }

    /// Wist ook de naam, het niveau en de posities uit eerdere avonden.
    func deletePlayer(_ player: Player) throws {
        let playerID = player.id
        try save {
            for evening in try evenings() {
                var teams = evening.teams
                var found = false
                for team in teams.indices {
                    for index in teams[team].players.indices where teams[team].players[index].id == playerID {
                        teams[team].players[index].name = nil
                        teams[team].players[index].halfPoints = nil
                        teams[team].players[index].positionCodes = []
                        found = true
                    }
                }
                guard found else { continue }
                evening.teams = teams
                evening.adjustments = evening.adjustments.filter { $0.playerID != playerID }
            }
            context.delete(player)
        }
    }

    func deleteGroup(_ group: RosterGroup, at date: Date) throws {
        try save {
            for evening in try openEvenings(groupID: group.id) { evening.closedAt = date }
            context.delete(group)
        }
    }

    /// Bewijs uit gesloten avonden, aangevuld met de avond die nu wordt beoordeeld.
    func evidence(reviewing current: PlayedEvening?, verdict: TeamVerdict?) throws -> [EveningEvidence] {
        try evenings().compactMap { evening in
            let isCurrent = evening.id == current?.id
            guard isCurrent || evening.closedAt != nil else { return nil }
            let teams = evening.teams
            guard !teams.isEmpty else { return nil }
            return EveningEvidence(
                startedAt: evening.startedAt,
                teams: teams.map { $0.players.map(\.id) },
                verdict: isCurrent ? verdict : evening.verdict,
                isLopsided: evening.isLopsided
            )
        }
    }

    private func apply(_ level: PlayerReview.Level, to player: Player, at date: Date) -> EveningAdjustment? {
        let step: Int
        let fromSuggestion: Bool
        switch level {
        case .ignoreSuggestion:
            player.evidenceStartsAt = date
            return nil
        case .manual(let value):
            step = value
            fromSuggestion = false
        case .acceptSuggestion(let value):
            step = value
            fromSuggestion = true
        }
        guard let new = SkillLevel.stepped(player.level, by: step) else { return nil }
        let adjustment = EveningAdjustment(
            id: UUID(),
            playerID: player.id,
            change: .level(old: player.level?.halfPoints, new: new.halfPoints),
            previousEvidenceStart: player.evidenceStartsAt,
            fromSuggestion: fromSuggestion
        )
        player.setLevel(new, at: date)
        return adjustment
    }

    private func evenings() throws -> [PlayedEvening] {
        try context.fetch(FetchDescriptor<PlayedEvening>())
    }

    private func openEvenings(groupID: UUID?) throws -> [PlayedEvening] {
        try evenings().filter { $0.closedAt == nil && $0.groupID == groupID }
    }

    private func fetchPlayer(_ id: UUID) throws -> Player? {
        try context.fetch(FetchDescriptor<Player>()).first { $0.id == id }
    }

    private func save(_ change: () throws -> Void) throws {
        do {
            try change()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
