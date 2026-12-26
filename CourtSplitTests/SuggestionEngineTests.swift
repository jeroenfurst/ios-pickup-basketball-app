import XCTest
@testable import CourtSplit

final class SuggestionEngineTests: XCTestCase {
    private let playerID = UUID()

    func testTwoTeamExamples() {
        XCTAssertEqual(step(evenings(strong: 5, of: 5)), 1)
        XCTAssertNil(step(evenings(strong: 4, of: 5)))
        XCTAssertEqual(step(evenings(strong: 5, of: 6)), 1)
        XCTAssertEqual(step(evenings(strong: 1, of: 6)), -1)
        XCTAssertNil(step(evenings(strong: 7, of: 10)))
    }

    func testBalancedEveningsCount() {
        let four = evenings(strong: 4, of: 4) + evenings(balanced: 1, from: 4)
        let suggestion = SuggestionEngine.suggestion(for: candidate(), evenings: four)
        XCTAssertEqual(suggestion, LevelSuggestion(playerID: playerID, step: 1, strongCount: 4, eveningCount: 5))
        XCTAssertNil(step(evenings(strong: 3, of: 3) + evenings(balanced: 3, from: 3)))
    }

    func testThreeTeamsCanSuggestDown() {
        XCTAssertEqual(step(evenings(strong: 0, of: 6, teams: 3)), -1)
    }

    func testFourTeamsNeverSuggestDown() {
        XCTAssertNil(step(evenings(strong: 0, of: 10, teams: 4)))
    }

    func testWindowUsesTenQualifyingEvenings() {
        let strong = evenings(strong: 5, of: 5)
        XCTAssertNil(step(strong + evenings(balanced: 10, from: 5)))
        let skipped = (5..<15).map { evening(day: $0, verdict: nil) }
        XCTAssertEqual(step(strong + skipped), 1)
    }

    func testIgnoresLopsidedAndEarlierEvenings() {
        let lopsided = (0..<5).map { evening(day: $0, verdict: .tooStrong(0), isLopsided: true) }
        XCTAssertNil(step(lopsided))
        // De eerste avond valt precies op het begin van de meetperiode en telt niet mee.
        let since = candidate(evidenceStartsAt: date(day: 0))
        XCTAssertNil(SuggestionEngine.suggestion(for: since, evenings: evenings(strong: 5, of: 5)))
        XCTAssertNotNil(SuggestionEngine.suggestion(for: since, evenings: evenings(strong: 6, of: 6)))
    }

    func testRespectsScaleLimits() {
        let strongest = candidate(level: SkillLevel(halfPoints: 10))
        XCTAssertNil(SuggestionEngine.suggestion(for: strongest, evenings: evenings(strong: 5, of: 5)))
        let weakest = candidate(level: SkillLevel(halfPoints: 2))
        XCTAssertNil(SuggestionEngine.suggestion(for: weakest, evenings: evenings(strong: 0, of: 6)))
    }

    func testTopShowsTwoStrongestThenByName() {
        let ali = UUID(), bo = UUID(), cas = UUID(), other = UUID()
        let played = (0..<6).map { day in
            // Ali en Bo missen de eerste avond, waarop Cas niet in het te sterke team zat.
            EveningEvidence(
                startedAt: date(day: day),
                teams: day == 0 ? [[other], [cas]] : [[ali, bo, cas], [other]],
                verdict: .tooStrong(0),
                isLopsided: false
            )
        }
        let players = [(cas, "Cas"), (bo, "Bo"), (ali, "Ali")].map {
            SuggestionCandidate(id: $0.0, name: $0.1, level: nil, evidenceStartsAt: nil)
        }
        XCTAssertNotNil(SuggestionEngine.suggestion(for: players[0], evenings: played))
        XCTAssertEqual(SuggestionEngine.top(for: players, evenings: played).map(\.playerID), [ali, bo])
    }

    func testLopsidedThreshold() {
        XCTAssertFalse(SuggestionEngine.isLopsided(totals: [24, 28], sizes: [4, 4]))
        XCTAssertTrue(SuggestionEngine.isLopsided(totals: [24, 29], sizes: [4, 4]))
        XCTAssertTrue(SuggestionEngine.isLopsided(totals: [29, 24], sizes: [4, 4]))
    }

    private func step(_ evenings: [EveningEvidence]) -> Int? {
        SuggestionEngine.suggestion(for: candidate(), evenings: evenings)?.step
    }

    private func candidate(level: SkillLevel? = nil, evidenceStartsAt: Date? = nil) -> SuggestionCandidate {
        SuggestionCandidate(id: playerID, name: "Sam", level: level, evidenceStartsAt: evidenceStartsAt)
    }

    private func evenings(strong: Int, of count: Int, teams: Int = 2) -> [EveningEvidence] {
        (0..<count).map { evening(day: $0, verdict: .tooStrong($0 < strong ? 0 : 1), teams: teams) }
    }

    private func evenings(balanced count: Int, from day: Int) -> [EveningEvidence] {
        (day..<day + count).map { evening(day: $0, verdict: .balanced) }
    }

    private func evening(
        day: Int, verdict: TeamVerdict?, teams: Int = 2, isLopsided: Bool = false
    ) -> EveningEvidence {
        let roster = (0..<teams).map { [$0 == 0 ? playerID : UUID()] }
        return EveningEvidence(startedAt: date(day: day), teams: roster, verdict: verdict, isLopsided: isLopsided)
    }

    private func date(day: Int) -> Date { Date(timeIntervalSince1970: Double(day) * 86_400) }
}
