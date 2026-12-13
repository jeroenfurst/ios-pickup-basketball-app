import XCTest
@testable import CourtSplit

final class TeamSplitterTests: XCTestCase {
    func testEightPlayersAcrossTwoTeams() throws {
        try assertSplit(count: 8, teamCount: 2, sizes: [4, 4])
    }

    func testThirteenPlayersAcrossThreeTeams() throws {
        try assertSplit(count: 13, teamCount: 3, sizes: [4, 4, 5])
    }

    func testTwentyOnePlayersAcrossFourTeams() throws {
        try assertSplit(count: 21, teamCount: 4, sizes: [5, 5, 5, 6])
    }

    func testMissingRatingsCountAsThreeAndStayUnset() throws {
        let players = makePlayers([nil, 5, 3, 1])
        let teams = try TeamSplitter.split(players, into: 2, minimumTeamSize: 2)

        XCTAssertEqual(players[0].skill, 3)
        XCTAssertEqual(teams.map(average), [3, 3])
        XCTAssertNil(teams.flatMap { $0 }.first { $0.id == players[0].id }?.rating)
    }

    func testTooFewPlayersAreRejected() {
        for teamCount in 2...4 {
            let players = makePlayers(Array(repeating: nil, count: teamCount * 2 - 1))
            XCTAssertThrowsError(try TeamSplitter.split(players, into: teamCount, minimumTeamSize: 2)) {
                XCTAssertEqual($0 as? TeamSplitter.SplitError, .tooFewPlayers)
            }
        }
    }

    func testOnlyFeasibleTeamCountsAreOffered() {
        XCTAssertEqual(TeamSplitter.teamCounts(for: 3, minimumTeamSize: 2), [])
        XCTAssertEqual(TeamSplitter.teamCounts(for: 4, minimumTeamSize: 2), [2])
        XCTAssertEqual(TeamSplitter.teamCounts(for: 15, minimumTeamSize: 5), [2, 3])
        XCTAssertEqual(TeamSplitter.teamCounts(for: 40, minimumTeamSize: 5), Array(2...8))
        XCTAssertEqual(TeamSplitter.teamCounts(for: 40, minimumTeamSize: 6), Array(2...6))
    }

    func testDuplicateNamesStillRepresentSeparatePlayers() throws {
        let players = (0..<8).map { _ in PlayerSnapshot(id: UUID(), name: "Sam", rating: 3) }
        let teams = try TeamSplitter.split(players, into: 2, minimumTeamSize: 2)

        assertUniqueMembership(teams, from: players)
    }

    func testSamePlayerCannotBePassedInTwice() {
        let players = makePlayers([1, 2, 3, 4])
        XCTAssertThrowsError(try TeamSplitter.split(players + [players[0]], into: 2, minimumTeamSize: 2)) {
            XCTAssertEqual($0 as? TeamSplitter.SplitError, .duplicatePlayer)
        }
    }

    func testSkewedRatingsBecomeMoreBalancedThanConsecutiveGroups() throws {
        // The initial greedy assignment has averages 3.2, 3.0 and 2.75.
        // A 5-for-4 swap makes all three averages 3.0.
        let players = makePlayers([5, 5, 5, 5, 5, 4, 4, 1, 1, 1, 1, 1, 1])
        let consecutive = [Array(players[0..<5]), Array(players[5..<9]), Array(players[9..<13])]
        let teams = try TeamSplitter.split(players, into: 3, minimumTeamSize: 2)

        XCTAssertLessThan(spread(teams), spread(consecutive))
        XCTAssertEqual(teams.map(average), [3, 3, 3])
        assertUniqueMembership(teams, from: players)
    }

    func testPositionsBreakAnOtherwiseEqualStrengthTie() throws {
        let positions: [Set<BasketballPosition>] = [
            [.pointGuard, .shootingGuard], [], [.pointGuard], [],
            [.center], [], [.center], []
        ]
        let players = positions.enumerated().map { index, positions in
            PlayerSnapshot(id: UUID(), name: "Speler \(index)", rating: 3, positions: positions)
        }
        let teams = try TeamSplitter.split(players, into: 2, minimumTeamSize: 4)

        for team in teams {
            XCTAssertEqual(team.filter { $0.positions.contains(.pointGuard) }.count, 1)
            XCTAssertEqual(team.filter { $0.positions.contains(.center) }.count, 1)
        }
        XCTAssertEqual(teams.map(average), [3, 3])
        assertUniqueMembership(teams, from: players)
    }

    func testFortyThreePlayersAcrossEightTeamsRespectTheMinimum() throws {
        let players = makePlayers((0..<43).map { $0 % 5 + 1 })
        let teams = try TeamSplitter.split(players, into: 8, minimumTeamSize: 5)

        XCTAssertEqual(teams.map(\.count).sorted(), [5, 5, 5, 5, 5, 6, 6, 6])
        assertUniqueMembership(teams, from: players)
        XCTAssertThrowsError(try TeamSplitter.split(players, into: 8, minimumTeamSize: 6)) {
            XCTAssertEqual($0 as? TeamSplitter.SplitError, .tooFewPlayers)
        }
    }

    func testManualSwapOnlyExchangesPlayersBetweenTeams() {
        let players = makePlayers([2, nil, 5, 3])
        let input = SplitInput(players: players, teamCount: 2, minimumTeamSize: 2)
        var result = SplitResult(input: input, teams: [Array(players.prefix(2)), Array(players.suffix(2))])

        let original = result.teams
        result.swap(players[0].id, with: players[1].id)
        result.swap(players[0].id, with: UUID())
        XCTAssertEqual(result.teams, original)

        result.swap(players[0].id, with: players[2].id)
        XCTAssertEqual(result.teams, [[players[2], players[1]], [players[0], players[3]]])
        XCTAssertEqual(result.input, input)
        assertUniqueMembership(result.teams, from: players)
    }

    func testInputDetectsChangesToSelectedPlayersAndTeamCount() {
        let players = makePlayers([nil, 1, 2, 3, 4, 5])
        let input = SplitInput(players: players, teamCount: 2, minimumTeamSize: 2)
        XCTAssertEqual(input, SplitInput(players: players.reversed(), teamCount: 2, minimumTeamSize: 2))
        XCTAssertNotEqual(input, SplitInput(players: Array(players.dropFirst()), teamCount: 2, minimumTeamSize: 2))
        XCTAssertNotEqual(input, SplitInput(players: players, teamCount: 3, minimumTeamSize: 2))
        XCTAssertNotEqual(input, SplitInput(players: players, teamCount: 2, minimumTeamSize: 3))

        var changed = players
        changed[0] = PlayerSnapshot(id: players[0].id, name: "Gewijzigd", rating: nil)
        XCTAssertNotEqual(input, SplitInput(players: changed, teamCount: 2, minimumTeamSize: 2))
        changed[0] = PlayerSnapshot(id: players[0].id, name: players[0].name, rating: 3)
        XCTAssertNotEqual(input, SplitInput(players: changed, teamCount: 2, minimumTeamSize: 2))
        changed[0] = PlayerSnapshot(id: players[0].id, name: players[0].name, rating: nil, positions: [.allround])
        XCTAssertNotEqual(input, SplitInput(players: changed, teamCount: 2, minimumTeamSize: 2))
    }

    private func assertSplit(count: Int, teamCount: Int, sizes: [Int]) throws {
        let players = makePlayers((0..<count).map { $0 % 5 + 1 })
        let teams = try TeamSplitter.split(players, into: teamCount, minimumTeamSize: 2)

        XCTAssertEqual(teams.map(\.count).sorted(), sizes)
        assertUniqueMembership(teams, from: players)
    }

    private func assertUniqueMembership(_ teams: [[PlayerSnapshot]], from players: [PlayerSnapshot]) {
        let assigned = teams.flatMap { $0 }.map(\.id)
        XCTAssertEqual(assigned.count, players.count)
        XCTAssertEqual(Set(assigned), Set(players.map(\.id)))
    }

    private func average(_ team: [PlayerSnapshot]) -> Double {
        Double(team.map(\.skill).reduce(0, +)) / Double(team.count)
    }

    private func spread(_ teams: [[PlayerSnapshot]]) -> Double {
        let averages = teams.map(average)
        return averages.max()! - averages.min()!
    }

    private func makePlayers(_ ratings: [Int?]) -> [PlayerSnapshot] {
        ratings.enumerated().map { index, rating in
            PlayerSnapshot(id: UUID(), name: "Speler \(index + 1)", rating: rating)
        }
    }
}
