import Foundation
import SwiftData

@Model
final class RosterGroup {
    @Attribute(.unique) var id: UUID
    var name: String
    @Relationship(deleteRule: .nullify, inverse: \Player.groups)
    var players: [Player] = []

    init(name: String) {
        id = UUID()
        self.name = name
    }

    static func roster(from players: [Player], in group: RosterGroup?) -> [Player] {
        if let group {
            let memberIDs = Set(group.players.map(\.id))
            return players.filter { $0.belongsToRoster && memberIDs.contains($0.id) }
        }
        return players.filter { $0.belongsToRoster && $0.isInDefaultGroup != false }
    }

    static func setMembership(_ included: Bool, for player: Player, in group: RosterGroup?) {
        if let group {
            if included {
                if !group.players.contains(where: { $0.id == player.id }) {
                    group.players.append(player)
                }
            } else {
                group.players.removeAll { $0.id == player.id }
            }
        } else {
            player.isInDefaultGroup = included
        }
    }
}
