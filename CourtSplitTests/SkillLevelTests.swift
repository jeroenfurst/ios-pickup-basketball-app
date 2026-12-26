import XCTest
@testable import CourtSplit

final class SkillLevelTests: XCTestCase {
    func testStepsStayInsideTheScale() {
        XCTAssertEqual(SkillLevel.stepped(nil, by: 1)?.halfPoints, 7)
        XCTAssertEqual(SkillLevel.stepped(nil, by: -1)?.halfPoints, 5)
        XCTAssertNil(SkillLevel.stepped(SkillLevel(halfPoints: 10), by: 1))
        XCTAssertNil(SkillLevel.stepped(SkillLevel(halfPoints: 2), by: -1))
        XCTAssertNil(SkillLevel(rating: 5, hasHalf: true))
        XCTAssertEqual(SkillLevel(rating: 3, hasHalf: true)?.text, "3½")
    }

    func testHalfLevelsAreBalanced() throws {
        let levels = [(3, true), (3, true), (3, false), (3, false)]
        let players = levels.map { rating, hasHalf in
            PlayerSnapshot(id: UUID(), name: "Speler", rating: rating, hasHalfLevel: hasHalf)
        }
        let teams = try TeamSplitter.split(players, into: 2, minimumTeamSize: 2)
        XCTAssertEqual(teams.map { $0.map(\.halfPoints).reduce(0, +) }, [13, 13])
    }

    func testOnlyARealLevelChangeRestartsEvidence() {
        let player = Player(name: "Sam", rating: 3)
        player.setLevel(SkillLevel(halfPoints: 6), at: Date(timeIntervalSince1970: 1))
        XCTAssertNil(player.evidenceStartsAt)
        player.setLevel(SkillLevel(halfPoints: 7), at: Date(timeIntervalSince1970: 2))
        XCTAssertEqual(player.rating, 3)
        XCTAssertEqual(player.snapshot.halfPoints, 7)
        XCTAssertEqual(player.evidenceStartsAt, Date(timeIntervalSince1970: 2))
    }
}
