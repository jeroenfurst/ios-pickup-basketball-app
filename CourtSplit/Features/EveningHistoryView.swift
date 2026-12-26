import SwiftData
import SwiftUI

struct EveningHistoryView: View {
    @Environment(\.modelContext) private var context
    @Environment(PremiumStore.self) private var premium
    @Query(sort: \PlayedEvening.startedAt, order: .reverse) private var storedEvenings: [PlayedEvening]
    @State private var eveningToDelete: PlayedEvening?
    @State private var showsSaveError = false

    private var evenings: [PlayedEvening] { storedEvenings.filter { $0.closedAt != nil } }

    var body: some View {
        List {
            ForEach(evenings) { evening in
                NavigationLink {
                    EveningDetailView(evening: evening)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(EveningCard.dateText(for: evening.startedAt))
                            .font(.headline)
                        EveningSummary(evening: evening)
                    }
                    .frame(minHeight: 44)
                }
                .courtRowBackground()
                .accessibilityIdentifier("history-evening")
                .swipeActions(allowsFullSwipe: false) {
                    Button("Verwijder avond", systemImage: "trash", role: .destructive) {
                        eveningToDelete = evening
                    }
                }
            }
        }
        .courtListStyle()
        .overlay {
            if evenings.isEmpty {
                ContentUnavailableView(
                    "Nog geen avonden",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Maak teams en tik op We gaan spelen om een avond te bewaren.")
                )
            }
        }
        .navigationTitle("Geschiedenis")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Avond verwijderen?", isPresented: Binding(
            get: { eveningToDelete != nil },
            set: { if !$0 { eveningToDelete = nil } }
        ), presenting: eveningToDelete) { evening in
            Button("Annuleer", role: .cancel) {}
            Button("Verwijder avond", role: .destructive) { delete(evening) }
        } message: { _ in
            Text("Niveaus en posities blijven staan. Deze avond telt niet meer mee voor suggesties.")
        }
        .alert("Opslaan is niet gelukt", isPresented: $showsSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Probeer het opnieuw.")
        }
    }

    private func delete(_ evening: PlayedEvening) {
        guard premium.isPremium else { return }
        do {
            try EveningJournal(context: context).delete(evening)
        } catch {
            showsSaveError = true
        }
    }
}

/// Groep en oordeel van een afgesloten avond.
private struct EveningSummary: View {
    let evening: PlayedEvening

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if let groupName = evening.groupName {
                Text(groupName)
            } else {
                Text("Standaardgroep")
            }
            switch evening.verdict {
            case nil: Text("Geen oordeel")
            case .balanced: Text("Gelijkwaardig")
            case .tooStrong(let index): Text("Team \(index + 1) te sterk")
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }
}

private struct EveningDetailView: View {
    let evening: PlayedEvening

    @Environment(\.modelContext) private var context
    @Environment(PremiumStore.self) private var premium
    @Query private var players: [Player]
    @State private var showsSaveError = false

    private var journal: EveningJournal { EveningJournal(context: context) }

    var body: some View {
        let adjustments = evening.adjustments
        let teams = evening.snapshots
        List {
            Section { EveningSummary(evening: evening) }
                .courtRowBackground()
            if !adjustments.isEmpty {
                Section("Aanpassingen") {
                    ForEach(adjustments) { adjustmentRow($0) }
                }
                .courtRowBackground()
            }
            ForEach(teams.indices, id: \.self) { index in
                Section("Team \(index + 1)") {
                    ForEach(teams[index]) { player in
                        HStack(spacing: 12) {
                            PlayerAvatar(name: player.name, color: Theme.teamColor(index))
                            Text(player.name)
                        }
                    }
                }
                .courtRowBackground()
            }
        }
        .courtListStyle()
        .navigationTitle(EveningCard.dateText(for: evening.startedAt))
        .navigationBarTitleDisplayMode(.inline)
        .alert("Opslaan is niet gelukt", isPresented: $showsSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Probeer het opnieuw.")
        }
    }

    @ViewBuilder
    private func adjustmentRow(_ adjustment: EveningAdjustment) -> some View {
        if let player = players.first(where: { $0.id == adjustment.playerID }) {
            VStack(alignment: .leading, spacing: 6) {
                Text(player.name)
                    .font(.headline)
                switch adjustment.change {
                case .level(let old, let new):
                    Text("Niveau \(levelText(old)) → \(levelText(new))")
                case .positions(let old, let new):
                    Text(verbatim: "\(positionText(old)) → \(positionText(new))")
                }
                if adjustment.undoneAt != nil {
                    Text("Ongedaan gemaakt")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else if (try? journal.canUndo(adjustment)) == true {
                    Button("Maak ongedaan") { undo(adjustment) }
                        .buttonStyle(.borderless)
                        .frame(minHeight: 44)
                        .accessibilityLabel(Text("Maak ongedaan") + Text(verbatim: ", \(player.name)"))
                        .accessibilityIdentifier("\(undoPrefix(adjustment))-\(player.name)")
                } else {
                    Text("Deze speler is later gewijzigd.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func undoPrefix(_ adjustment: EveningAdjustment) -> String {
        if case .level = adjustment.change { return "undo-level" }
        return "undo-positions"
    }

    private func levelText(_ halfPoints: Int?) -> String {
        halfPoints.flatMap(SkillLevel.init(halfPoints:))?.text ?? String(localized: "Onbekend")
    }

    private func positionText(_ codes: [String]) -> String {
        codes.isEmpty
            ? String(localized: "Geen positie")
            : BasketballPosition.summary(BasketballPosition.positions(from: codes))
    }

    private func undo(_ adjustment: EveningAdjustment) {
        guard premium.isPremium else { return }
        do {
            try journal.undo(adjustment.id, in: evening, at: .now)
        } catch {
            showsSaveError = true
        }
    }
}
