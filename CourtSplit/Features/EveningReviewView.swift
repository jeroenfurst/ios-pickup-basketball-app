import SwiftData
import SwiftUI

struct EveningReviewView: View {
    enum Outcome { case saved, skipped }

    let evening: PlayedEvening
    let players: [Player]
    let finished: (Outcome) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(PremiumStore.self) private var premium
    @State private var verdict: TeamVerdict?
    @State private var steps: [UUID: Int] = [:]
    @State private var chosenPositions: [UUID: Set<BasketballPosition>] = [:]
    @State private var decisions: [UUID: PlayerReview.Level] = [:]
    @State private var positionPlayer: Player?
    @State private var showsSaveError = false

    private var journal: EveningJournal { EveningJournal(context: context) }

    private var suggestions: [LevelSuggestion] {
        guard let evidence = try? journal.evidence(reviewing: evening, verdict: verdict) else { return [] }
        let present = Set(evening.teams.flatMap(\.players).map(\.id))
        let candidates = players
            .filter { present.contains($0.id) && steps[$0.id] == nil }
            .map {
                SuggestionCandidate(
                    id: $0.id, name: $0.name, level: $0.level, evidenceStartsAt: $0.evidenceStartsAt
                )
            }
        return SuggestionEngine.top(for: candidates, evenings: evidence)
    }

    /// Alleen spelers met een echte wijziging of een antwoord op een zichtbare suggestie.
    private func reviews(for suggestions: [LevelSuggestion]) -> [PlayerReview] {
        let suggested = Set(suggestions.map(\.playerID))
        return players.compactMap { player in
            let level = steps[player.id].map { PlayerReview.Level.manual(step: $0) }
                ?? (suggested.contains(player.id) ? decisions[player.id] : nil)
            let positions = chosenPositions[player.id].flatMap { $0 == player.positions ? nil : $0 }
            guard level != nil || positions != nil else { return nil }
            return PlayerReview(playerID: player.id, level: level, positions: positions)
        }
    }

    var body: some View {
        let suggestions = self.suggestions
        let reviews = self.reviews(for: suggestions)
        NavigationStack {
            List {
                verdictSection
                playerSections
                if !suggestions.isEmpty {
                    Section("Suggesties") {
                        ForEach(suggestions) { suggestionRow($0) }
                    }
                    .courtRowBackground()
                }
            }
            .courtListStyle()
            .navigationTitle("Hoe was het \(EveningCard.weekdayText(for: evening.startedAt))?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sluit") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: 12) {
                    Button("Sla over", action: skip)
                        .buttonStyle(CourtSecondaryButtonStyle())
                        .accessibilityIdentifier("skip-review")
                    Button("Bewaar") { save(reviews) }
                        .buttonStyle(CourtPrimaryButtonStyle())
                        .disabled(verdict == nil && reviews.isEmpty)
                        .accessibilityIdentifier("save-review")
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
            }
            .navigationDestination(item: $positionPlayer) { player in
                Form {
                    Section {
                        PositionPicker(positions: Binding(
                            get: { chosenPositions[player.id] ?? player.positions },
                            set: { chosenPositions[player.id] = $0 }
                        ))
                    } footer: {
                        Text("Kies één of meer posities, of kies Allround voor een speler die overal inzetbaar is.")
                    }
                    .listRowBackground(Theme.card)
                }
                .courtListStyle()
                .navigationTitle(player.name)
            }
            .onChange(of: suggestions.map(\.playerID)) { _, visible in
                decisions = decisions.filter { visible.contains($0.key) }
            }
            .alert("Opslaan is niet gelukt", isPresented: $showsSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Probeer het opnieuw.")
            }
        }
    }

    private var verdictSection: some View {
        Section("Waren de teams gelijkwaardig?") {
            verdictRow(.balanced, title: "Ja", identifier: "verdict-balanced")
            ForEach(evening.teams.indices, id: \.self) { index in
                verdictRow(
                    .tooStrong(index),
                    title: "Team \(index + 1) te sterk",
                    identifier: "verdict-team-\(index + 1)"
                )
            }
        }
        .courtRowBackground()
    }

    private func verdictRow(_ value: TeamVerdict, title: LocalizedStringKey, identifier: String) -> some View {
        let isSelected = verdict == value
        return Button {
            verdict = isSelected ? nil : value
        } label: {
            HStack {
                Text(title)
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Theme.accent : Color.secondary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    private var playerSections: some View {
        let teams = evening.snapshots
        return ForEach(teams.indices, id: \.self) { index in
            Section {
                ForEach(teams[index]) { snapshot in
                    if let player = players.first(where: { $0.id == snapshot.id }) {
                        playerRow(player, teamIndex: index)
                    } else {
                        Text(snapshot.name)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Team \(index + 1)")
            } footer: {
                if index == teams.count - 1 {
                    Text("Pas alleen spelers aan die opvielen. Een stap is een half niveau.")
                }
            }
            .courtRowBackground()
        }
    }

    private func playerRow(_ player: Player, teamIndex: Int) -> some View {
        let step = steps[player.id]
        let positions = chosenPositions[player.id] ?? player.positions
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                PlayerAvatar(name: player.name, color: Theme.teamColor(teamIndex))
                Text(player.name)
                Spacer(minLength: 8)
                Text(levelText(player.level, step: step))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { playerActions(player, step: step, positions: positions) }
                VStack(alignment: .leading, spacing: 8) {
                    playerActions(player, step: step, positions: positions)
                }
            }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func playerActions(_ player: Player, step: Int?, positions: Set<BasketballPosition>) -> some View {
        stepButton("Zwakker", player: player, value: -1, step: step)
            .accessibilityIdentifier("weaker-\(player.name)")
        stepButton("Sterker", player: player, value: 1, step: step)
            .accessibilityIdentifier("stronger-\(player.name)")
        Button {
            positionPlayer = player
        } label: {
            if positions.isEmpty {
                Text("Positie")
            } else {
                Text(BasketballPosition.summary(positions))
            }
        }
        .buttonStyle(ChoiceButtonStyle(isSelected: positions != player.positions))
        .accessibilityLabel(
            positions.isEmpty
                ? Text("Positie") + Text(verbatim: ", \(player.name)")
                : Text(verbatim: "\(BasketballPosition.summary(positions)), \(player.name)")
        )
        .accessibilityHint(Text("Positie wijzigen"))
        .accessibilityIdentifier("positions-\(player.name)")
    }

    private func stepButton(
        _ title: LocalizedStringKey, player: Player, value: Int, step: Int?
    ) -> some View {
        Button(title) {
            steps[player.id] = step == value ? nil : value
        }
        .buttonStyle(ChoiceButtonStyle(isSelected: step == value))
        .disabled(SkillLevel.stepped(player.level, by: value) == nil)
        .accessibilityLabel(Text(title) + Text(verbatim: ", \(player.name)"))
        .accessibilityAddTraits(step == value ? .isSelected : [])
    }

    @ViewBuilder
    private func suggestionRow(_ suggestion: LevelSuggestion) -> some View {
        if let player = players.first(where: { $0.id == suggestion.playerID }) {
            let accept = PlayerReview.Level.acceptSuggestion(step: suggestion.step)
            VStack(alignment: .leading, spacing: 8) {
                Text("\(player.name) zat \(suggestion.strongCount) van de \(suggestion.eveningCount) keer in het te sterke team.")
                Text("Niveau \(levelText(player.level, step: suggestion.step))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack(spacing: 8) {
                    decisionButton("Negeer", value: .ignoreSuggestion, player: player)
                        .accessibilityIdentifier("ignore-\(player.name)")
                    decisionButton("Pas aan", value: accept, player: player)
                        .accessibilityIdentifier("accept-\(player.name)")
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func decisionButton(
        _ title: LocalizedStringKey, value: PlayerReview.Level, player: Player
    ) -> some View {
        let isSelected = decisions[player.id] == value
        return Button(title) { decisions[player.id] = isSelected ? nil : value }
            .buttonStyle(ChoiceButtonStyle(isSelected: isSelected))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func levelText(_ level: SkillLevel?, step: Int?) -> String {
        let current = level?.text ?? String(localized: "Onbekend")
        guard let step, let new = SkillLevel.stepped(level, by: step) else { return current }
        return "\(current) → \(new.text)"
    }

    private func save(_ reviews: [PlayerReview]) {
        guard premium.isPremium else { return }
        do {
            try journal.review(evening, verdict: verdict, players: reviews, at: .now)
            finished(.saved)
        } catch {
            showsSaveError = true
        }
    }

    private func skip() {
        guard premium.isPremium else { return }
        do {
            try journal.skip(evening, at: .now)
            finished(.skipped)
        } catch {
            showsSaveError = true
        }
    }
}

/// Compacte keuzeknop, gevuld als hij is gekozen.
private struct ChoiceButtonStyle: ButtonStyle {
    let isSelected: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isSelected ? Theme.ink : Theme.accent)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(isSelected ? Theme.orange : Theme.accent.opacity(0.12), in: Capsule())
            .contentShape(Capsule())
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
    }
}
