import Foundation

struct PlayerSnapshot: Equatable, Identifiable {
    let id: UUID
    let name: String
    let rating: Int?

    var skill: Int { rating ?? 3 }
}

enum TeamSplitter {
    enum SplitError: Error, Equatable {
        case invalidTeamCount
        case tooFewPlayers
        case duplicatePlayer
    }

    static func teamCounts(for playerCount: Int) -> [Int] {
        (2...4).filter { $0 * 2 <= playerCount }
    }

    static func split(_ players: [PlayerSnapshot], into teamCount: Int) throws -> [[PlayerSnapshot]] {
        guard (2...4).contains(teamCount) else { throw SplitError.invalidTeamCount }
        guard teamCounts(for: players.count).contains(teamCount) else { throw SplitError.tooFewPlayers }
        guard Set(players.map(\.id)).count == players.count else { throw SplitError.duplicatePlayer }

        let capacities = (0..<teamCount).map { index in
            players.count / teamCount + (index < players.count % teamCount ? 1 : 0)
        }
        var teams = Array(repeating: [PlayerSnapshot](), count: teamCount)
        var totals = Array(repeating: 0, count: teamCount)

        for player in players.sorted(by: { $0.skill > $1.skill }) {
            let team = teams.indices.filter { teams[$0].count < capacities[$0] }.min { left, right in
                totals[left] * capacities[right] < totals[right] * capacities[left]
            }!
            teams[team].append(player)
            totals[team] += player.skill
        }

        // All team averages have the same denominator when scaled by this product.
        // Comparing integers makes the stopping condition independent of rounding.
        let commonDenominator = Set(capacities).reduce(1, *)
        let weights = capacities.map { commonDenominator / $0 }

        while let swap = bestSwap(in: teams, totals: totals, weights: weights) {
            let player = teams[swap.leftTeam][swap.leftPlayer]
            let other = teams[swap.rightTeam][swap.rightPlayer]
            teams[swap.leftTeam][swap.leftPlayer] = other
            teams[swap.rightTeam][swap.rightPlayer] = player
            totals[swap.leftTeam] += other.skill - player.skill
            totals[swap.rightTeam] += player.skill - other.skill
        }

        return teams
    }

    private struct Swap {
        let leftTeam: Int
        let leftPlayer: Int
        let rightTeam: Int
        let rightPlayer: Int
    }

    private static func bestSwap(in teams: [[PlayerSnapshot]], totals: [Int], weights: [Int]) -> Swap? {
        let averages = zip(totals, weights).map { $0 * $1 }
        var bestScore = score(averages)
        var best: Swap?

        // Players of equal skill produce the same score, so try one per level and team.
        let candidates = teams.map { team in
            (1...5).compactMap { skill in team.firstIndex { $0.skill == skill } }
        }
        for left in teams.indices {
            for right in teams.indices.dropFirst(left + 1) {
                for first in candidates[left] {
                    for second in candidates[right] {
                        let difference = teams[left][first].skill - teams[right][second].skill
                        guard difference != 0 else { continue }
                        var updated = averages
                        updated[left] -= difference * weights[left]
                        updated[right] += difference * weights[right]
                        let newScore = score(updated)
                        if newScore < bestScore {
                            bestScore = newScore
                            best = Swap(leftTeam: left, leftPlayer: first, rightTeam: right, rightPlayer: second)
                        }
                    }
                }
            }
        }
        return best
    }

    private static func score(_ averages: [Int]) -> (spread: Int, squaredDifferences: Double) {
        let spread = averages.max()! - averages.min()!
        var squaredDifferences = 0.0
        for left in averages.indices {
            for right in averages.indices.dropFirst(left + 1) {
                let difference = Double(averages[left] - averages[right])
                squaredDifferences += difference * difference
            }
        }
        return (spread, squaredDifferences)
    }
}
