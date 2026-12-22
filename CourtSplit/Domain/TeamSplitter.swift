import Foundation

struct PlayerSnapshot: Equatable, Identifiable {
    let id: UUID
    let name: String
    let level: SkillLevel?
    let positions: Set<BasketballPosition>

    init(
        id: UUID,
        name: String,
        rating: Int?,
        positions: Set<BasketballPosition> = [],
        hasHalfLevel: Bool = false
    ) {
        self.id = id
        self.name = name
        level = SkillLevel(rating: rating, hasHalf: hasHalfLevel)
        self.positions = positions
    }

    var rating: Int? { level?.rating }
    var halfPoints: Int { level?.halfPoints ?? SkillLevel.unknownHalfPoints }
    var skill: Double { Double(halfPoints) / 2 }
}

enum TeamSplitter {
    static let supportedTeamCounts = 2...8

    enum SplitError: Error, Equatable {
        case invalidTeamCount
        case invalidMinimumTeamSize
        case tooFewPlayers
        case duplicatePlayer
    }

    static func teamCounts(for playerCount: Int, minimumTeamSize: Int) -> [Int] {
        guard minimumTeamSize >= 2 else { return [] }
        return supportedTeamCounts.filter { playerCount / $0 >= minimumTeamSize }
    }

    static func split(
        _ players: [PlayerSnapshot],
        into teamCount: Int,
        minimumTeamSize: Int
    ) throws -> [[PlayerSnapshot]] {
        guard supportedTeamCounts.contains(teamCount) else { throw SplitError.invalidTeamCount }
        guard minimumTeamSize >= 2 else { throw SplitError.invalidMinimumTeamSize }
        guard players.count / teamCount >= minimumTeamSize else { throw SplitError.tooFewPlayers }
        guard Set(players.map(\.id)).count == players.count else { throw SplitError.duplicatePlayer }

        let capacities = (0..<teamCount).map { index in
            players.count / teamCount + (index < players.count % teamCount ? 1 : 0)
        }
        var teams = Array(repeating: [PlayerSnapshot](), count: teamCount)
        var balance = Array(repeating: TeamBalance(), count: teamCount)

        for player in players.sorted(by: { $0.halfPoints > $1.halfPoints }) {
            let team = teams.indices.filter { teams[$0].count < capacities[$0] }.min { left, right in
                balance[left].halfPoints * capacities[right] < balance[right].halfPoints * capacities[left]
            }!
            teams[team].append(player)
            balance[team].adjust(for: player, by: 1)
        }

        // Fixed capacities give all ratios a common denominator for integer comparisons.
        let commonDenominator = Set(capacities).reduce(1, *)
        let weights = capacities.map { commonDenominator / $0 }
        let specialistRoles = Set(players.flatMap(\.positions).compactMap(\.role))

        while let swap = bestSwap(in: teams, balance: balance, weights: weights, roles: specialistRoles) {
            let player = teams[swap.leftTeam][swap.leftPlayer]
            let other = teams[swap.rightTeam][swap.rightPlayer]
            teams[swap.leftTeam][swap.leftPlayer] = other
            teams[swap.rightTeam][swap.rightPlayer] = player
            balance[swap.leftTeam].replace(player, with: other)
            balance[swap.rightTeam].replace(other, with: player)
        }

        return teams
    }

    private struct Swap {
        let leftTeam: Int
        let leftPlayer: Int
        let rightTeam: Int
        let rightPlayer: Int
    }

    private struct PlayerProfile: Hashable {
        let halfPoints: Int
        let positions: Set<BasketballPosition>

        init(_ player: PlayerSnapshot) {
            halfPoints = player.halfPoints
            positions = player.positions
        }
    }

    private struct TeamBalance {
        var halfPoints = 0
        var roleCounts = [0, 0, 0]
        var positions: [BasketballPosition: Int] = [:]

        mutating func adjust(for player: PlayerSnapshot, by amount: Int) {
            halfPoints += player.halfPoints * amount
            for position in player.positions {
                positions[position, default: 0] += amount
            }
            let roles = player.positions.contains(.allround)
                ? Set(roleCounts.indices)
                : Set(player.positions.compactMap(\.role))
            for role in roles {
                roleCounts[role] += amount
            }
        }

        mutating func replace(_ outgoing: PlayerSnapshot, with incoming: PlayerSnapshot) {
            adjust(for: outgoing, by: -1)
            adjust(for: incoming, by: 1)
        }
    }

    private static func bestSwap(
        in teams: [[PlayerSnapshot]],
        balance: [TeamBalance],
        weights: [Int],
        roles: Set<Int>
    ) -> Swap? {
        var bestScore = score(balance, weights: weights, roles: roles)
        var best: Swap?

        // A swap only needs one representative of each skill and position combination.
        let profiles = teams.map { $0.map(PlayerProfile.init) }
        let candidates = profiles.map { team in
            var seen: Set<PlayerProfile> = []
            return team.indices.filter { seen.insert(team[$0]).inserted }
        }
        for left in teams.indices {
            for right in teams.indices.dropFirst(left + 1) {
                for first in candidates[left] {
                    for second in candidates[right] {
                        guard profiles[left][first] != profiles[right][second] else { continue }
                        var updated = balance
                        let firstPlayer = teams[left][first]
                        let secondPlayer = teams[right][second]
                        updated[left].replace(firstPlayer, with: secondPlayer)
                        updated[right].replace(secondPlayer, with: firstPlayer)
                        let newScore = score(updated, weights: weights, roles: roles)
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

    private static func score(
        _ teams: [TeamBalance],
        weights: [Int],
        roles: Set<Int>
    ) -> (skillSpread: Int, missingRoles: Int, positionSpread: Int, skillDifferences: Double) {
        let averages = zip(teams, weights).map { $0.halfPoints * $1 }
        let spread = averages.max()! - averages.min()!
        let missingRoles = teams.reduce(0) { total, team in
            total + roles.filter { team.roleCounts[$0] == 0 }.count
        }
        let positionSpread = BasketballPosition.allCases.reduce(0) { total, position in
            let ratios = zip(teams, weights).map { $0.positions[position, default: 0] * $1 }
            return total + ratios.max()! - ratios.min()!
        }
        var squaredDifferences = 0.0
        for left in averages.indices {
            for right in averages.indices.dropFirst(left + 1) {
                let difference = Double(averages[left] - averages[right])
                squaredDifferences += difference * difference
            }
        }
        return (spread, missingRoles, positionSpread, squaredDifferences)
    }
}
