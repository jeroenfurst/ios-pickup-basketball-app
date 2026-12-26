import Foundation

enum TeamVerdict: Hashable {
    case balanced
    /// Index van het te sterke team, vanaf 0.
    case tooStrong(Int)
}

/// Wat een gespeelde avond zegt over de niveaus van de spelers.
struct EveningEvidence {
    let startedAt: Date
    let teams: [[UUID]]
    let verdict: TeamVerdict?
    let isLopsided: Bool
}

struct LevelSuggestion: Equatable, Identifiable {
    let playerID: UUID
    /// Halve stap omhoog (1) of omlaag (-1).
    let step: Int
    let strongCount: Int
    let eveningCount: Int

    var id: UUID { playerID }
}

struct SuggestionCandidate {
    let id: UUID
    let name: String
    let level: SkillLevel?
    let evidenceStartsAt: Date?
}

enum SuggestionEngine {
    private static let window = 10
    private static let minimumEvenings = 5
    private static let maximumSuggestions = 2
    /// Deelbaar door 2 tot en met 8 teams, zodat alle scores gehele getallen zijn.
    private static let scale = 840

    private struct Tally {
        let sum: Int
        let strongCount: Int
        let eveningCount: Int
    }

    static func suggestion(for player: SuggestionCandidate, evenings: [EveningEvidence]) -> LevelSuggestion? {
        scored(player, evenings: evenings)?.suggestion
    }

    static func top(for players: [SuggestionCandidate], evenings: [EveningEvidence]) -> [LevelSuggestion] {
        let found = players.compactMap { player in
            scored(player, evenings: evenings).map { (player: player, result: $0) }
        }
        let sorted = found.sorted { left, right in
            // Kruisvermenigvuldiging vergelijkt de gemiddelden zonder afronding.
            let leftScore = abs(left.result.tally.sum) * right.result.tally.eveningCount
            let rightScore = abs(right.result.tally.sum) * left.result.tally.eveningCount
            if leftScore != rightScore { return leftScore > rightScore }
            return left.player.name.localizedStandardCompare(right.player.name) == .orderedAscending
        }
        return sorted.prefix(maximumSuggestions).map { $0.result.suggestion }
    }

    /// Waar als de gemiddelde teamniveaus meer dan een half niveau uiteenlopen.
    static func isLopsided(totals: [Int], sizes: [Int]) -> Bool {
        for (left, leftSize) in zip(totals, sizes) where leftSize > 0 {
            for (right, rightSize) in zip(totals, sizes) where rightSize > 0 {
                if left * rightSize - right * leftSize > leftSize * rightSize { return true }
            }
        }
        return false
    }

    private static func scored(
        _ player: SuggestionCandidate,
        evenings: [EveningEvidence]
    ) -> (suggestion: LevelSuggestion, tally: Tally)? {
        let tally = Self.tally(for: player, evenings: evenings)
        guard tally.eveningCount >= minimumEvenings,
              abs(tally.sum) >= 2 * scale,
              // Minstens 0,3 per avond.
              10 * abs(tally.sum) >= 3 * scale * tally.eveningCount else { return nil }
        let step = tally.sum > 0 ? 1 : -1
        guard SkillLevel.stepped(player.level, by: step) != nil else { return nil }
        let suggestion = LevelSuggestion(
            playerID: player.id, step: step, strongCount: tally.strongCount, eveningCount: tally.eveningCount
        )
        return (suggestion, tally)
    }

    private static func tally(for player: SuggestionCandidate, evenings: [EveningEvidence]) -> Tally {
        let relevant = evenings.filter { evening in
            evening.verdict != nil
                && !evening.isLopsided
                && player.evidenceStartsAt.map { evening.startedAt > $0 } != false
                && evening.teams.contains { $0.contains(player.id) }
        }
        let recent = relevant.sorted { $0.startedAt > $1.startedAt }.prefix(window)
        var sum = 0
        var strongCount = 0
        for evening in recent {
            guard case .tooStrong(let strongTeam) = evening.verdict else { continue }
            let share = scale / evening.teams.count
            if evening.teams.indices.contains(strongTeam), evening.teams[strongTeam].contains(player.id) {
                sum += scale - share
                strongCount += 1
            } else {
                sum -= share
            }
        }
        return Tally(sum: sum, strongCount: strongCount, eveningCount: recent.count)
    }
}
