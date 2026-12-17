import SwiftUI

struct MembershipEditor: View {
    let players: [Player]
    let save: ([(Player, Bool)]) -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var selectedIDs: Set<UUID>
    @State private var search = ""
    @State private var showsSaveError = false
    private let originalIDs: Set<UUID>

    private var matches: [Player] { Player.matching(search, in: players) }

    init(group: RosterGroup?, players: [Player], save: @escaping ([(Player, Bool)]) -> Bool) {
        self.players = players
        self.save = save
        let memberIDs = Set(RosterGroup.roster(from: players, in: group).map(\.id))
        originalIDs = memberIDs
        _selectedIDs = State(initialValue: memberIDs)
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(matches) { player in
                    let isSelected = selectedIDs.contains(player.id)
                    Button {
                        if isSelected {
                            selectedIDs.remove(player.id)
                        } else {
                            selectedIDs.insert(player.id)
                        }
                    } label: {
                        HStack {
                            Text(player.name)
                                .foregroundStyle(.primary)
                            Spacer(minLength: 12)
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? Theme.accent : Color.secondary)
                                .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .courtRowBackground()
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier("member-\(player.name)")
                }
            }
            .courtListStyle()
            .overlay {
                if players.isEmpty {
                    ContentUnavailableView("Nog geen spelers", systemImage: "person.crop.circle")
                } else if matches.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
            .searchable(text: $search, prompt: "Zoek speler")
            .navigationTitle("Spelers koppelen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuleer", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bewaar") {
                        let changedIDs = selectedIDs.symmetricDifference(originalIDs)
                        let changes = players.filter { changedIDs.contains($0.id) }.map {
                            ($0, selectedIDs.contains($0.id))
                        }
                        if save(changes) { dismiss() } else { showsSaveError = true }
                    }
                    .disabled(originalIDs == selectedIDs)
                    .accessibilityIdentifier("save-membership")
                }
            }
            .alert("Opslaan is niet gelukt", isPresented: $showsSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Probeer het opnieuw.")
            }
        }
    }
}
