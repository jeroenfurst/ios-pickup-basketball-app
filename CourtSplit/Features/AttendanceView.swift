import SwiftData
import SwiftUI

struct AttendanceView: View {
    let group: RosterGroup?
    let openPlayers: () -> Void
    let openGroups: () -> Void

    @Environment(PremiumStore.self) private var premium
    @Query(sort: \Player.name) private var storedPlayers: [Player]
    @State private var selectedIDs: Set<UUID> = []
    @State private var search = ""
    @State private var teamCount = 2
    @State private var minimumTeamSize = 4
    @State private var result: SplitResult?
    @State private var needsNewSplit = false
    @State private var showsResult = false
    @State private var showsSplitError = false

    private var players: [Player] { RosterGroup.roster(from: storedPlayers, in: group) }

    private var selectedPlayers: [PlayerSnapshot] {
        players.filter { selectedIDs.contains($0.id) }.map(\.snapshot)
    }

    private var teamOptions: [Int] {
        TeamSplitter.teamCounts(for: selectedPlayers.count, minimumTeamSize: minimumTeamSize)
    }

    private var input: SplitInput {
        SplitInput(players: selectedPlayers, teamCount: teamCount, minimumTeamSize: minimumTeamSize)
    }

    private var validResult: SplitResult? {
        guard result?.input == input else { return nil }
        return result
    }

    var body: some View {
        NavigationStack {
            Group {
                if players.isEmpty {
                    ContentUnavailableView {
                        VStack(spacing: 16) {
                            CourtLogoMark()
                                .frame(width: 96, height: 96)
                            Text("Voeg eerst spelers toe")
                                .font(.system(.title2, design: .rounded, weight: .bold))
                        }
                    } description: {
                        Text("Maak een spelerslijst om aan te geven wie er vandaag meedoet.")
                    } actions: {
                        Button("Naar spelers", action: openPlayers)
                            .buttonStyle(CourtPrimaryButtonStyle())
                            .frame(maxWidth: 260)
                    }
                    .background(Theme.background.ignoresSafeArea())
                } else {
                    attendanceList
                }
            }
            .navigationTitle("Indelen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { CourtWordmark() }
                if premium.isPremium {
                    ToolbarItem(placement: .topBarLeading) {
                        ActiveGroupButton(group: group, action: openGroups)
                    }
                }
                if !players.isEmpty {
                    ToolbarItem(placement: .primaryAction) { selectionMenu }
                }
            }
            .sheet(isPresented: $showsResult) {
                if let validResult {
                    TeamResultView(teams: validResult.teams, redistribute: makeTeams) { first, second in
                        result?.swap(first, with: second)
                    }
                }
            }
            .onChange(of: input) { _, snapshot in
                if result?.input != snapshot { invalidateResult() }
            }
            .onChange(of: players.map(\.id)) { _, currentIDs in
                selectedIDs.formIntersection(currentIDs)
            }
            .alert("Indelen is niet gelukt", isPresented: $showsSplitError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Controleer de selectie en probeer opnieuw.")
            }
        }
    }

    private var attendanceList: some View {
        let matches = Player.matching(search, in: players)
        return List {
            Section {
                Label {
                    Text("\(selectedPlayers.count) van \(players.count) aanwezig")
                } icon: {
                    Image(systemName: "person.2.fill")
                        .foregroundStyle(Theme.accent)
                }
                .font(.system(.headline, design: .rounded, weight: .bold))
                .monospacedDigit()
                .accessibilityIdentifier("attendance-count")
                ViewThatFits(in: .horizontal) {
                    HStack {
                        teamPicker
                        Spacer(minLength: 12)
                        minimumPicker
                    }
                    VStack(alignment: .leading) {
                        teamPicker
                        minimumPicker
                    }
                }
            }
            .courtRowBackground()

            Section("Spelers") {
                if matches.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
                ForEach(matches) { player in
                    attendanceRow(player)
                }
            }
        }
        .courtListStyle()
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Zoek speler")
        .safeAreaInset(edge: .bottom, spacing: 0) { splitAction }
    }

    private func attendanceRow(_ player: Player) -> some View {
        let isSelected = selectedIDs.contains(player.id)
        return Button {
            invalidateResult()
            if isSelected {
                selectedIDs.remove(player.id)
            } else {
                selectedIDs.insert(player.id)
            }
        } label: {
            HStack(spacing: 12) {
                PlayerAvatar(
                    name: player.name,
                    color: isSelected ? Theme.orange : Theme.separator,
                    foreground: isSelected ? Theme.ink : .primary
                )
                VStack(alignment: .leading, spacing: 3) {
                    Text(player.name)
                        .foregroundStyle(.primary)
                    if !player.positions.isEmpty {
                        Text(BasketballPosition.summary(player.positions))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Theme.accent : Color.secondary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .courtRowBackground()
        .accessibilityValue(isSelected ? Text("Aanwezig") : Text("Afwezig"))
        .accessibilityIdentifier("attendance-\(player.name)")
    }

    private var selectionMenu: some View {
        Menu {
            Button("Selecteer iedereen", systemImage: "checkmark.circle") {
                replaceSelection(with: Set(players.map(\.id)))
            }
            .disabled(selectedPlayers.count == players.count)
            Button("Deselecteer iedereen", systemImage: "circle") {
                replaceSelection(with: [])
            }
            .disabled(selectedIDs.isEmpty)
        } label: {
            Label("Aanwezigheid wijzigen", systemImage: "checklist")
        }
        .accessibilityIdentifier("bulk-selection")
    }

    private var splitAction: some View {
        VStack(spacing: 6) {
            if !teamOptions.contains(teamCount) {
                Text("Kies minstens \(teamCount * minimumTeamSize) spelers voor \(teamCount) teams.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("minimum-required")
            }
            if needsNewSplit {
                Text("De vorige indeling is vervallen.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Button {
                if validResult == nil { makeTeams() }
                showsResult = validResult != nil
            } label: {
                Text(validResult == nil ? LocalizedStringKey("Maak teams") : "Bekijk teams")
            }
            .buttonStyle(CourtPrimaryButtonStyle())
            .disabled(!teamOptions.contains(teamCount))
            .accessibilityIdentifier("make-teams")
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var teamPicker: some View {
        Menu {
            ForEach(teamOptions, id: \.self) { count in
                Button {
                    teamCount = count
                } label: {
                    if count == teamCount {
                        Label("\(count) teams", systemImage: "checkmark")
                    } else {
                        Text("\(count) teams")
                    }
                }
            }
        } label: {
            settingLabel("\(teamCount) teams")
        }
        .disabled(teamOptions.isEmpty)
        .accessibilityIdentifier("team-count")
    }

    private var minimumPicker: some View {
        Menu {
            ForEach(2...max(5, players.count / 2, minimumTeamSize), id: \.self) { minimum in
                Button {
                    minimumTeamSize = minimum
                } label: {
                    if minimum == minimumTeamSize {
                        Label("\(minimum) spelers", systemImage: "checkmark")
                    } else {
                        Text("\(minimum) spelers")
                    }
                }
            }
        } label: {
            settingLabel("Minimaal \(minimumTeamSize) per team")
        }
        .accessibilityIdentifier("minimum-team-size")
    }

    private func settingLabel(_ title: LocalizedStringKey) -> some View {
        Label(title, systemImage: "chevron.up.chevron.down")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .background(Theme.accent.opacity(0.12), in: Capsule())
    }

    private func replaceSelection(with ids: Set<UUID>) {
        guard ids != selectedIDs else { return }
        invalidateResult()
        selectedIDs = ids
    }

    private func invalidateResult() {
        guard result != nil else { return }
        result = nil
        needsNewSplit = true
        showsResult = false
    }

    private func makeTeams() {
        let snapshot = input
        do {
            let teams = try TeamSplitter.split(
                snapshot.players.shuffled(), into: snapshot.teamCount, minimumTeamSize: snapshot.minimumTeamSize
            )
            result = SplitResult(
                input: snapshot,
                teams: teams.map { team in
                    team.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
                }
            )
            needsNewSplit = false
        } catch {
            showsSplitError = true
        }
    }
}
