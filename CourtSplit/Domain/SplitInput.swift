import Foundation

struct SplitInput: Equatable {
    let players: [PlayerSnapshot]
    let teamCount: Int

    init(players: [PlayerSnapshot], teamCount: Int) {
        self.players = players.sorted { $0.id.uuidString < $1.id.uuidString }
        self.teamCount = teamCount
    }
}
