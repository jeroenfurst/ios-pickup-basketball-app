import SwiftUI

struct PlayerEditor: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused: Bool
    @State private var name: String
    @State private var rating: Int?
    @State private var showsSaveError = false

    private let isNewPlayer: Bool
    private let save: (String, Int?) -> Bool

    init(player: Player?, save: @escaping (String, Int?) -> Bool) {
        _name = State(initialValue: player?.name ?? "")
        _rating = State(initialValue: player?.rating)
        isNewPlayer = player == nil
        self.save = save
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        PlayerAvatar(name: trimmedName, size: 72)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section {
                    TextField("Naam", text: $name)
                        .textContentType(.name)
                        .textInputAutocapitalization(.words)
                        .focused($nameFocused)
                        .accessibilityIdentifier("player-name")
                }
                .listRowBackground(Theme.card)
                Section {
                    Picker("Vaardigheidsniveau", selection: $rating) {
                        Text("Niet ingesteld").tag(nil as Int?)
                        ForEach(1...5, id: \.self) { value in
                            Text("\(value)").tag(Optional(value))
                        }
                    }
                    .pickerStyle(.menu)
                } footer: {
                    Text("Zonder niveau telt een speler mee als niveau 3.")
                }
                .listRowBackground(Theme.card)
            }
            .courtListStyle()
            .navigationTitle(isNewPlayer ? LocalizedStringKey("Speler toevoegen") : "Speler wijzigen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuleer", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bewaar") {
                        if save(trimmedName, rating) {
                            dismiss()
                        } else {
                            showsSaveError = true
                        }
                    }
                    .disabled(trimmedName.isEmpty)
                    .accessibilityIdentifier("save-player")
                }
            }
            .onAppear { nameFocused = isNewPlayer }
            .alert("Opslaan is niet gelukt", isPresented: $showsSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Probeer het opnieuw.")
            }
        }
    }
}
