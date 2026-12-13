import Foundation
import SwiftData

@Model
final class Player {
    @Attribute(.unique) var id: UUID
    var name: String
    var rating: Int?

    init(id: UUID = UUID(), name: String, rating: Int? = nil) {
        self.id = id
        self.name = name
        self.rating = rating
    }

    var snapshot: PlayerSnapshot {
        PlayerSnapshot(id: id, name: name, rating: rating)
    }
}
