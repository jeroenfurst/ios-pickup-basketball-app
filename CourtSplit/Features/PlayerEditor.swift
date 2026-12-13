import SwiftUI

struct PlayerEditor: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused: Bool
    @State private var name: String
    @State private var rating: Int?
    @State private var positions: Set<BasketballPosition>
    @State private var showsSaveError = false

    private let isNewPlayer: Bool
    private let save: (String, Int?, Set<BasketballPosition>) -> Bool

    init(player: Player?, save: @escaping (String, Int?, Set<BasketballPosition>) -> Bool) {
        _name = State(initialValue: player?.name ?? "")
        _rating = State(initialValue: player?.rating)
        _positions = State(initialValue: player?.positions ?? [])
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
                        Text("Onbekend").tag(nil as Int?)
                        ForEach(1...5, id: \.self) { value in
                            Text(Self.levelLabel(value)).tag(Optional(value))
                        }
                    }
                    .pickerStyle(.menu)
                } footer: {
                    if let rating {
                        Text(Self.levelDescription(rating))
                    } else {
                        Text("Zonder niveau telt een speler mee als niveau 3.")
                    }
                }
                .courtRowBackground()
                Section {
                    ForEach(BasketballPosition.allCases, id: \.self) { position in
                        Toggle(position.title, isOn: Binding(
                            get: { positions.contains(position) },
                            set: { setPosition(position, isOn: $0) }
                        ))
                        .accessibilityIdentifier("position-\(position.rawValue)")
                    }
                } header: {
                    Text("Posities")
                } footer: {
                    Text("Kies één of meer posities, of kies Allround voor een speler die overal inzetbaar is.")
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
                        if save(trimmedName, rating, positions) {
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

    private func setPosition(_ position: BasketballPosition, isOn: Bool) {
        if !isOn {
            positions.remove(position)
        } else if position == .allround {
            positions = [.allround]
        } else {
            positions.remove(.allround)
            positions.insert(position)
        }
    }

    static func levelLabel(_ rating: Int) -> LocalizedStringKey {
        switch rating {
        case 1: "1 · Beginner"
        case 2: "2 · Recreatief"
        case 3: "3 · Gemiddeld"
        case 4: "4 · Gevorderd"
        case 5: "5 · Sterk"
        default: "Onbekend"
        }
    }

    private static func levelDescription(_ rating: Int) -> LocalizedStringKey {
        switch rating {
        case 1: "Leert de spelregels en basistechniek."
        case 2: "Speelt af en toe en beheerst de basis."
        case 3: "Speelt regelmatig en kan goed meedoen in een gemengd team."
        case 4: "Speelt met veel controle en maakt ook onder druk goede keuzes."
        case 5: "Maakt meestal het verschil in een recreatieve wedstrijd."
        default: "Zonder niveau telt een speler mee als niveau 3."
        }
    }
}
