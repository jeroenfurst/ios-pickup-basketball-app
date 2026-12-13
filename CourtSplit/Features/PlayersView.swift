import SwiftData
import SwiftUI

struct PlayersView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Player.name) private var storedPlayers: [Player]
    @State private var editor: EditorRoute?
    @State private var showsSaveError = false
    @State private var search = ""

    private struct EditorRoute: Identifiable {
        let id = UUID()
        let player: Player?
    }

    private var players: [Player] { storedPlayers.filter(\.belongsToRoster) }

    var body: some View {
        NavigationStack {
            Group {
                if players.isEmpty {
                    ContentUnavailableView {
                        Label("Nog geen spelers", systemImage: "person.crop.circle")
                    } description: {
                        Text("Tik op het plusteken om een speler toe te voegen.")
                    }
                } else {
                    playerList
                }
            }
            .navigationTitle("Spelers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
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
                PlayerEditor(player: route.player) { name, rating, positions in
                    saveChanges {
                        if let player = route.player {
                            player.name = name
                            player.rating = rating
                            player.positions = positions
                        } else {
                            context.insert(Player(name: name, rating: rating, positions: positions))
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
        let matches = Player.matching(search, in: players)
        return List {
            Section {
                ForEach(matches) { player in
                    Button {
                        editor = EditorRoute(player: player)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(player.name)
                                .foregroundStyle(.primary)
                            if let rating = player.rating {
                                Text(PlayerEditor.levelLabel(rating))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            if !player.positions.isEmpty {
                                Text(BasketballPosition.summary(player.positions))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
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
        }
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Zoek speler")
        .overlay {
            if matches.isEmpty {
                ContentUnavailableView.search(text: search)
            }
        }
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
