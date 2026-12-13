import SwiftData
import SwiftUI

struct PlayersView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Player.name) private var players: [Player]
    @State private var editor: EditorRoute?
    @State private var showsSaveError = false

    private struct EditorRoute: Identifiable {
        let id = UUID()
        let player: Player?
    }

    private var missingExamples: [PlayerSnapshot] {
        let ids = Set(players.map(\.id))
        return ExamplePlayers.players.filter { !ids.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if players.isEmpty {
                    ContentUnavailableView {
                        VStack(spacing: 16) {
                            CourtLogoMark()
                                .frame(width: 96, height: 96)
                            Text("Nog geen spelers")
                                .font(.system(.title2, design: .rounded, weight: .bold))
                        }
                    } description: {
                        Text("Voeg je eigen spelers toe of probeer Court Split met fictieve spelers.")
                    } actions: {
                        exampleButton
                            .buttonStyle(CourtSecondaryButtonStyle())
                            .frame(maxWidth: 320)
                    }
                    .background(Theme.background.ignoresSafeArea())
                } else {
                    playerList
                }
            }
            .navigationTitle("Spelers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { CourtWordmark() }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editor = EditorRoute(player: nil)
                    } label: {
                        Label("Speler toevoegen", systemImage: "plus")
                    }
                    .accessibilityIdentifier("add-player")
                }
            }
            .sheet(item: $editor) { route in
                PlayerEditor(player: route.player) { name, rating in
                    saveChanges {
                        if let player = route.player {
                            player.name = name
                            player.rating = rating
                        } else {
                            context.insert(Player(name: name, rating: rating))
                        }
                    }
                }
            }
            .alert("Opslaan is niet gelukt", isPresented: $showsSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Probeer het opnieuw.")
            }
        }
    }

    private var playerList: some View {
        List {
            Section {
                ForEach(players) { player in
                    Button {
                        editor = EditorRoute(player: player)
                    } label: {
                        HStack(spacing: 12) {
                            PlayerAvatar(name: player.name)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(player.name)
                                    .foregroundStyle(.primary)
                                if let rating = player.rating {
                                    RatingDots(rating: rating)
                                }
                            }
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .courtRowBackground()
                    .accessibilityIdentifier("roster-\(player.name)")
                    .swipeActions {
                        Button(role: .destructive) {
                            showsSaveError = !saveChanges { context.delete(player) }
                        } label: {
                            Label("Verwijder speler", systemImage: "trash")
                        }
                    }
                }
            }
            if !missingExamples.isEmpty {
                Section { exampleButton.courtRowBackground() }
            }
        }
        .courtListStyle()
    }

    private var exampleButton: some View {
        Button {
            showsSaveError = !saveChanges {
                for example in missingExamples {
                    context.insert(Player(id: example.id, name: example.name, rating: example.rating))
                }
            }
        } label: {
            Label("Voeg voorbeeldspelers toe", systemImage: "person.2.badge.plus")
                .frame(minHeight: 44)
        }
        .accessibilityIdentifier("add-examples")
    }

    private func saveChanges(_ change: () -> Void) -> Bool {
        change()
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            return false
        }
    }
}
