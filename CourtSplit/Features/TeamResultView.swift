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
                            Text(player.name)
                        }
                    } header: {
                        Text(TeamShareText.teamName(index + 1))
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
                    ShareLink(item: TeamShareText.format(teams)) {
                        Label("Delen", systemImage: "square.and.arrow.up")
                    }
                    .accessibilityIdentifier("share-teams")
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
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
