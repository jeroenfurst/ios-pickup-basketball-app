import SwiftData
import SwiftUI

struct PlayersView: View {
    let group: RosterGroup?
    let openGroups: () -> Void

    @Environment(PremiumStore.self) private var premium
    @Environment(\.modelContext) private var context
    @Query(sort: \Player.name) private var storedPlayers: [Player]
    @State private var editor: EditorRoute?
    @State private var showsSaveError = false
    @State private var search = ""
    @State private var playerToDelete: Player?

    private struct EditorRoute: Identifiable {
        let id = UUID()
        let player: Player?
    }

    @State private var showsMembershipEditor = false

    private var players: [Player] { RosterGroup.roster(from: storedPlayers, in: group) }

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
                        Text("Tik op het plusteken om een speler toe te voegen.")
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
                if premium.isPremium {
                    ToolbarItem(placement: .topBarLeading) {
                        ActiveGroupButton(group: group, action: openGroups)
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showsMembershipEditor = true
                        } label: {
                            Label("Spelers koppelen", systemImage: "link")
                        }
                        .accessibilityIdentifier("link-players")
                    }
                }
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
                PlayerEditor(player: route.player) { name, level, positions in
                    guard group == nil || premium.isPremium else { return false }
                    return saveChanges {
                        if let player = route.player {
                            player.name = name
                            player.setLevel(level, at: .now)
                            player.positions = positions
                        } else {
                            let player = Player(name: name, rating: level?.rating, positions: positions)
                            if group != nil { player.isInDefaultGroup = false }
                            context.insert(player)
                            if let group {
                                RosterGroup.setMembership(true, for: player, in: group)
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $showsMembershipEditor) {
                if premium.isPremium {
                    MembershipEditor(group: group, players: storedPlayers.filter(\.belongsToRoster)) { changes in
                        guard premium.isPremium else { return false }
                        return saveChanges {
                            for (player, isMember) in changes {
                                RosterGroup.setMembership(isMember, for: player, in: group)
                            }
                        }
                    }
                }
            }
            .onChange(of: premium.isPremium) { _, isPremium in
                if !isPremium { showsMembershipEditor = false }
            }
            .alert("Speler overal verwijderen?", isPresented: Binding(
                get: { playerToDelete != nil },
                set: { if !$0 { playerToDelete = nil } }
            ), presenting: playerToDelete) { player in
                Button("Annuleer", role: .cancel) {}
                Button("Verwijder speler", role: .destructive) { deletePlayer(player) }
            } message: { player in
                Text("Het profiel van \(player.name) wordt uit alle groepen verwijderd.")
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
                        HStack(spacing: 12) {
                            PlayerAvatar(name: player.name)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(player.name)
                                    .foregroundStyle(.primary)
                                if let level = player.level {
                                    Text(PlayerEditor.levelLabel(level))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    RatingDots(level: level)
                                        .accessibilityHidden(true)
                                }
                                if !player.positions.isEmpty {
                                    Text(BasketballPosition.summary(player.positions))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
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
                    .swipeActions(allowsFullSwipe: group == nil && player.groups?.isEmpty != false) {
                        if let group {
                            Button {
                                guard premium.isPremium else { return }
                                showsSaveError = !saveChanges {
                                    RosterGroup.setMembership(false, for: player, in: group)
                                }
                            } label: {
                                Label("Ontkoppel speler", systemImage: "link.badge.minus")
                            }
                            .tint(Theme.accent)
                        }
                        Button(role: .destructive) {
                            if group != nil || player.groups?.isEmpty == false {
                                playerToDelete = player
                            } else {
                                deletePlayer(player)
                            }
                        } label: {
                            Label("Verwijder speler", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .courtListStyle()
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Zoek speler")
        .overlay {
            if matches.isEmpty {
                ContentUnavailableView.search(text: search)
            }
        }
    }

    private func deletePlayer(_ player: Player) {
        do {
            try EveningJournal(context: context).deletePlayer(player)
        } catch {
            showsSaveError = true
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
