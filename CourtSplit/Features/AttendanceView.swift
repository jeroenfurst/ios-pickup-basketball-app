import SwiftData
import SwiftUI

struct AttendanceView: View {
    let openPlayers: () -> Void

    @Query(sort: \Player.name) private var players: [Player]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedIDs: Set<UUID> = []
    @State private var preferredTeamCount = 2
    @State private var result: SplitResult?
    @State private var needsNewSplit = false
    @State private var showsResult = false
    @State private var showsSplitError = false

    private var selectedPlayers: [PlayerSnapshot] {
        players.filter { selectedIDs.contains($0.id) }.map(\.snapshot)
    }

    private var teamOptions: [Int] {
        TeamSplitter.teamCounts(for: selectedPlayers.count)
    }

    private var teamCount: Int {
        teamOptions.contains(preferredTeamCount) ? preferredTeamCount : 2
    }

    private var input: SplitInput {
        SplitInput(players: selectedPlayers, teamCount: teamCount)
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
            }
            .sheet(isPresented: $showsResult) {
                if let validResult {
                    TeamResultView(teams: validResult.teams, redistribute: makeTeams)
                }
            }
            .onChange(of: input) { _, snapshot in
                if result?.input != snapshot { invalidateResult() }
                if !teamOptions.contains(preferredTeamCount) { preferredTeamCount = 2 }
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
        List {
            Section {
                Group {
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 4) {
                            attendanceCount
                            teamPicker
                        }
                    } else {
                        HStack {
                            attendanceCount
                            Spacer(minLength: 8)
                            teamPicker
                        }
                    }
                }
                .padding(.vertical, 6)
            }
            .courtRowBackground()

            Section("Spelers") {
                ForEach(players) { player in
                    let isSelected = selectedIDs.contains(player.id)
                    Button {
                        updateSelection(player.id, isSelected: !isSelected)
                    } label: {
                        HStack(spacing: 12) {
                            PlayerAvatar(
                                name: player.name,
                                color: isSelected ? Theme.orange : Theme.separator
                            )
                            Text(player.name)
                                .foregroundStyle(.primary)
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
            }
        }
        .courtListStyle()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 6) {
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
                .disabled(teamOptions.isEmpty)
                .accessibilityIdentifier("make-teams")
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        }
    }

    private var attendanceCount: some View {
        Label {
            Text("\(selectedPlayers.count) aanwezig")
        } icon: {
            Image(systemName: "person.2.fill")
                .foregroundStyle(Theme.accent)
        }
        .font(.system(.title3, design: .rounded, weight: .bold))
        .monospacedDigit()
            .accessibilityIdentifier("attendance-count")
    }

    @ViewBuilder
    private var teamPicker: some View {
        if teamOptions.isEmpty {
            Text("Kies minstens 4 spelers")
                .font(.footnote)
                .foregroundStyle(.secondary)
        } else {
            Menu {
                ForEach(teamOptions, id: \.self) { count in
                    Button {
                        guard count != teamCount else { return }
                        invalidateResult()
                        preferredTeamCount = count
                    } label: {
                        if count == teamCount {
                            Label("\(count) teams", systemImage: "checkmark")
                        } else {
                            Text("\(count) teams")
                        }
                    }
                }
            } label: {
                Label("\(teamCount) teams", systemImage: "chevron.up.chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Theme.accent.opacity(0.12), in: Capsule())
            }
            .accessibilityIdentifier("team-count")
        }
    }

    private func updateSelection(_ id: UUID, isSelected: Bool) {
        guard selectedIDs.contains(id) != isSelected else { return }
        invalidateResult()
        if isSelected {
            selectedIDs.insert(id)
        } else {
            selectedIDs.remove(id)
        }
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
            let teams = try TeamSplitter.split(snapshot.players.shuffled(), into: snapshot.teamCount)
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

private struct SplitResult {
    let input: SplitInput
    let teams: [[PlayerSnapshot]]
}
