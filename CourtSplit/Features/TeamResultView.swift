import SwiftUI

struct TeamResultView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isSwapping = false
    @State private var firstPlayerID: UUID?

    let teams: [[PlayerSnapshot]]
    let redistribute: () -> Void
    let swap: (UUID, UUID) -> Void

    private var firstTeam: Int? {
        guard let firstPlayerID else { return nil }
        return teams.firstIndex { team in team.contains { $0.id == firstPlayerID } }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(teams.indices, id: \.self) { index in
                    Section {
                        ForEach(teams[index]) { player in
                            if isSwapping {
                                swapButton(player, teamIndex: index)
                            } else {
                                playerLabel(player)
                                    .accessibilityIdentifier("team-\(index + 1)-\(player.name)")
                            }
                        }
                    } header: {
                        Text("Team \(index + 1) · \(teams[index].count) spelers")
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("result-team-\(index + 1)")
                    }
                }
            }
            .navigationTitle("Teamindeling")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Gereed") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isSwapping.toggle()
                        firstPlayerID = nil
                    } label: {
                        if isSwapping {
                            Label("Annuleer wissel", systemImage: "xmark")
                        } else {
                            Label("Wissel spelers", systemImage: "arrow.left.arrow.right")
                        }
                    }
                    .accessibilityIdentifier("toggle-swap")
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if isSwapping {
                    Text(firstPlayerID == nil
                         ? LocalizedStringKey("Kies de eerste speler.")
                         : "Kies een speler uit een ander team.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.bar)
                } else {
                    Button(action: redistribute) {
                        Label("Opnieuw verdelen", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity, minHeight: 30)
                    }
                    .buttonStyle(.bordered)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(.bar)
                }
            }
        }
    }

    private func swapButton(_ player: PlayerSnapshot, teamIndex: Int) -> some View {
        let isFirst = player.id == firstPlayerID
        return Button {
            if isFirst {
                firstPlayerID = nil
            } else if let firstPlayerID {
                swap(firstPlayerID, player.id)
                self.firstPlayerID = nil
                isSwapping = false
            } else {
                firstPlayerID = player.id
            }
        } label: {
            HStack {
                playerLabel(player)
                Spacer()
                if isFirst {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(firstTeam == teamIndex && !isFirst)
        .accessibilityValue(isFirst ? Text("Geselecteerd om te wisselen") : Text(""))
        .accessibilityIdentifier("swap-team-\(teamIndex + 1)-\(player.name)")
    }

    private func playerLabel(_ player: PlayerSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(player.name)
            if !player.positions.isEmpty {
                Text(BasketballPosition.summary(player.positions))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
