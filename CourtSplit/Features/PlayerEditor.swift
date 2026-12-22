import SwiftUI

struct PlayerEditor: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused: Bool
    @State private var name: String
    @State private var level: SkillLevel?
    @State private var positions: Set<BasketballPosition>
    @State private var showsSaveError = false

    private let isNewPlayer: Bool
    private let currentLevel: SkillLevel?
    private let save: (String, SkillLevel?, Set<BasketballPosition>) -> Bool

    init(player: Player?, save: @escaping (String, SkillLevel?, Set<BasketballPosition>) -> Bool) {
        _name = State(initialValue: player?.name ?? "")
        _level = State(initialValue: player?.level)
        _positions = State(initialValue: player?.positions ?? [])
        currentLevel = player?.level
        isNewPlayer = player == nil
        self.save = save
    }

    private var levelOptions: [SkillLevel] {
        (1...5).compactMap { SkillLevel(rating: $0, hasHalf: false) }
            + [currentLevel].compactMap { $0 }.filter(\.hasHalf)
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
                    Picker("Vaardigheidsniveau", selection: $level) {
                        Text("Onbekend").tag(nil as SkillLevel?)
                        ForEach(levelOptions.sorted(), id: \.self) { value in
                            Text(Self.levelLabel(value)).tag(Optional(value))
                        }
                    }
                    .pickerStyle(.menu)
                } footer: {
                    if let level {
                        Text(Self.levelDescription(level))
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
                        if save(trimmedName, level, positions) {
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

    static func levelLabel(_ level: SkillLevel) -> LocalizedStringKey {
        switch level.halfPoints {
        case 2: "1 · Beginner"
        case 3: "1½ · Tussen beginner en recreatief"
        case 4: "2 · Recreatief"
        case 5: "2½ · Tussen recreatief en gemiddeld"
        case 6: "3 · Gemiddeld"
        case 7: "3½ · Tussen gemiddeld en gevorderd"
        case 8: "4 · Gevorderd"
        case 9: "4½ · Tussen gevorderd en sterk"
        case 10: "5 · Sterk"
        default: "Onbekend"
        }
    }

    private static func levelDescription(_ level: SkillLevel) -> LocalizedStringKey {
        if level.hasHalf { return "Een half niveau komt uit een terugblik en telt mee bij het indelen." }
        return switch level.rating {
        case 1: "Leert de spelregels en basistechniek."
        case 2: "Speelt af en toe en beheerst de basis."
        case 3: "Speelt regelmatig en kan goed meedoen in een gemengd team."
        case 4: "Speelt met veel controle en maakt ook onder druk goede keuzes."
        case 5: "Maakt meestal het verschil in een recreatieve wedstrijd."
        default: "Zonder niveau telt een speler mee als niveau 3."
        }
    }
}
