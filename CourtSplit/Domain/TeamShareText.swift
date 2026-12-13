import Foundation

enum TeamShareText {
    static func teamName(_ number: Int) -> String {
        String(localized: "Team \(number)")
    }

    static func format(_ teams: [[PlayerSnapshot]]) -> String {
        let sections = teams.enumerated().map { index, players in
            ([teamName(index + 1)] + players.map { "• \($0.name)" }).joined(separator: "\n")
        }
        return (["Court Split"] + sections).joined(separator: "\n\n")
    }
}
