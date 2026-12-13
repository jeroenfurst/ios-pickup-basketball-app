import SwiftUI

struct TeamResultView: View {
    @Environment(\.dismiss) private var dismiss

    let teams: [[PlayerSnapshot]]
    let redistribute: () -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(teams.indices, id: \.self) { index in
                    Section {
                        ForEach(teams[index]) { player in
                            HStack(spacing: 12) {
                                PlayerAvatar(name: player.name, color: Theme.teamColor(index))
                                Text(player.name)
                            }
                            .frame(minHeight: 44)
                            .courtRowBackground()
                        }
                    } header: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(Theme.teamColor(index))
                                .frame(width: 12, height: 12)
                                .accessibilityHidden(true)
                            Text(TeamShareText.teamName(index + 1))
                                .font(.system(.headline, design: .rounded, weight: .bold))
                                .foregroundStyle(.primary)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityIdentifier("result-team-\(index + 1)")
                            Spacer()
                            Text("\(teams[index].count) spelers")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .textCase(nil)
                    }
                }
            }
            .courtListStyle()
            .navigationTitle("Teamindeling")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Gereed") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: TeamShareText.format(teams)) {
                        Label("Delen", systemImage: "square.and.arrow.up")
                    }
                    .accessibilityIdentifier("share-teams")
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                Button(action: redistribute) {
                    Label("Opnieuw verdelen", systemImage: "arrow.clockwise")
                }
                .buttonStyle(CourtSecondaryButtonStyle())
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
            }
        }
    }
}
