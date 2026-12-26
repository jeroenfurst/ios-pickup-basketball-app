import Foundation

/// Een niveau van 1 tot en met 5 in halve stappen, bewaard als dubbele waarde.
struct SkillLevel: Hashable, Comparable {
    static let unknownHalfPoints = 6

    let halfPoints: Int

    init?(halfPoints: Int) {
        guard (2...10).contains(halfPoints) else { return nil }
        self.halfPoints = halfPoints
    }

    init?(rating: Int?, hasHalf: Bool) {
        guard let rating, (1...5).contains(rating) else { return nil }
        self.init(halfPoints: rating * 2 + (hasHalf ? 1 : 0))
    }

    var rating: Int { halfPoints / 2 }
    var hasHalf: Bool { !halfPoints.isMultiple(of: 2) }
    var text: String { hasHalf ? "\(rating)½" : "\(rating)" }

    static func stepped(_ level: SkillLevel?, by step: Int) -> SkillLevel? {
        SkillLevel(halfPoints: (level?.halfPoints ?? unknownHalfPoints) + step)
    }

    static func < (left: SkillLevel, right: SkillLevel) -> Bool {
        left.halfPoints < right.halfPoints
    }
}
