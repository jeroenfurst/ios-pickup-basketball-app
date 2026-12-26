#if DEBUG && targetEnvironment(simulator)
import Foundation
import SwiftData

/// Fictieve spelers voor de UI-tests en de App Store-screenshots. Zit niet in de Release-app.
@MainActor
enum SampleData {
    static func seedIfRequested(_ context: ModelContext) {
        let environment = ProcessInfo.processInfo.environment
        guard environment["COURT_SPLIT_TEST_STORE"] != nil,
              (try? context.fetchCount(FetchDescriptor<Player>())) == 0 else { return }
        if environment["COURT_SPLIT_SAMPLE_DATA"] == "1" {
            try? seed(context)
        } else if let names = environment["COURT_SPLIT_TEST_PLAYERS"] {
            for name in names.split(separator: ",") {
                context.insert(Player(name: String(name), rating: nil, positions: []))
            }
            try? context.save()
        }
    }

    private static func seed(_ context: ModelContext) throws {
        let isDutch = Bundle.main.preferredLocalizations.first == "nl"
        let profiles: [(String, Int, Set<BasketballPosition>)] = [
            ("Sam Meijer", 6, [.shootingGuard]), ("Ari Visser", 8, [.pointGuard]),
            ("Bo Jansen", 4, [.smallForward]), ("Eva de Wit", 6, [.center]),
            ("Jules Smit", 7, [.powerForward]), ("Mila Bakker", 5, [.pointGuard, .shootingGuard]),
            ("Noa van Dijk", 7, [.center]), ("Tess Vos", 6, [.allround]),
            ("Daan Mulder", 4, [.powerForward]), ("Lina Kuiper", 6, [.smallForward])
        ]
        let players = profiles.map { name, halfPoints, positions in
            let player = Player(name: name, rating: halfPoints / 2, positions: positions)
            player.hasHalfLevel = halfPoints.isMultiple(of: 2) ? nil : true
            return player
        }
        for player in players { context.insert(player) }
        let tuesday = RosterGroup(name: isDutch ? "Dinsdag" : "Tuesday")
        let friday = RosterGroup(name: isDutch ? "Vrijdag" : "Friday")
        context.insert(tuesday)
        context.insert(friday)
        tuesday.players = players
        friday.players = Array(players.prefix(6))
        try context.save()
        UserDefaults.standard.set(tuesday.id.uuidString, forKey: "selectedRosterGroupID")

        let calendar = Calendar.current
        let lastTuesday = calendar.nextDate(
            after: .now,
            matching: DateComponents(hour: 20, minute: 0, weekday: 3),
            matchingPolicy: .nextTime,
            direction: .backward
        ) ?? .now
        let journal = EveningJournal(context: context)

        func start(_ firstTeam: [Int], weeksAgo: Int) throws -> PlayedEvening {
            let date = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: lastTuesday) ?? lastTuesday
            let teams = [firstTeam, players.indices.filter { !firstTeam.contains($0) }]
            return try journal.start(teams.map { $0.map { players[$0].snapshot } }, group: tuesday, at: date)
        }

        // Sam zit vijf van de zes keer in het te sterke team.
        let strongTeams = [
            [0, 1, 2, 4, 7], [0, 4, 5, 7, 9], [1, 3, 5, 6, 8], [0, 2, 5, 6, 7], [0, 1, 4, 8, 9], [0, 3, 4, 5, 9]
        ]
        for (index, team) in strongTeams.enumerated() {
            let weeksAgo = strongTeams.count - index
            let evening = try start(team, weeksAgo: weeksAgo)
            let changes = weeksAgo > 1 ? [] : [
                PlayerReview(playerID: players[6].id, level: .manual(step: 1), positions: nil),
                PlayerReview(playerID: players[2].id, level: nil, positions: [.smallForward, .powerForward])
            ]
            let closedAt = evening.startedAt.addingTimeInterval(7_200)
            try journal.review(evening, verdict: .tooStrong(0), players: changes, at: closedAt)
        }
        _ = try start([0, 1, 2, 4, 7], weeksAgo: 0)
    }
}
#endif
