import Foundation

struct SplitInput: Equatable {
    let players: [PlayerSnapshot]
    let teamCount: Int
    let minimumTeamSize: Int

    init(players: [PlayerSnapshot], teamCount: Int, minimumTeamSize: Int) {
        self.players = players.sorted { $0.id.uuidString < $1.id.uuidString }
        self.teamCount = teamCount
        self.minimumTeamSize = minimumTeamSize
    }
}

struct SplitResult {
    let input: SplitInput
    private(set) var teams: [[PlayerSnapshot]]

    init(input: SplitInput, teams: [[PlayerSnapshot]]) {
        self.input = input
        self.teams = teams
    }

    mutating func swap(_ firstID: UUID, with secondID: UUID) {
        guard let firstTeam = teams.firstIndex(where: { $0.contains { $0.id == firstID } }),
              let secondTeam = teams.firstIndex(where: { $0.contains { $0.id == secondID } }),
              firstTeam != secondTeam,
              let first = teams[firstTeam].firstIndex(where: { $0.id == firstID }),
              let second = teams[secondTeam].firstIndex(where: { $0.id == secondID }) else { return }

        let player = teams[firstTeam][first]
        teams[firstTeam][first] = teams[secondTeam][second]
        teams[secondTeam][second] = player
    }
}
