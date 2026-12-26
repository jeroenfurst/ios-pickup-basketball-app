import SwiftData
import SwiftUI

struct ActiveGroupButton: View {
    let group: RosterGroup?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let group {
                    Text(group.name)
                } else {
                    Text("Standaardgroep")
                }
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .frame(maxWidth: 105)
        }
        .accessibilityHint("Wissel van groep")
    }
}

struct GroupsView: View {
    let groups: [RosterGroup]
    let activeGroup: RosterGroup?
    let select: (RosterGroup?) -> Void

    @Environment(PremiumStore.self) private var premium
    @Environment(\.modelContext) private var context
    @State private var showsPremium = false
    @State private var showsHistory = false
    @State private var editor: EditorRoute?
    @State private var groupToDelete: RosterGroup?
    @State private var showsSaveError = false

    private struct EditorRoute: Identifiable {
        let id = UUID()
        var group: RosterGroup?
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    groupRow(nil)
                    if premium.isPremium {
                        ForEach(groups) { group in
                            groupRow(group)
                                .swipeActions(allowsFullSwipe: false) {
                                    Button("Verwijder groep", systemImage: "trash", role: .destructive) {
                                        groupToDelete = group
                                    }
                                    Button("Naam wijzigen", systemImage: "pencil") {
                                        editor = EditorRoute(group: group)
                                    }
                                    .tint(Theme.accent)
                                }
                        }
                    }
                    Button {
                        if premium.isPremium {
                            editor = EditorRoute(group: nil)
                        } else {
                            showsPremium = true
                        }
                    } label: {
                        Label("Groep toevoegen", systemImage: premium.isPremium ? "plus" : "lock")
                    }
                    .accessibilityIdentifier("add-group")
                } footer: {
                    if premium.isPremium {
                        Text("Kies welke groep je gebruikt bij Spelers en Indelen.")
                    } else {
                        Text("Met Premium kun je meerdere groepen beheren en terugblikken op gespeelde avonden.")
                    }
                }
                .courtRowBackground()

                if premium.isPremium {
                    Section {
                        Button { showsHistory = true } label: {
                            HStack {
                                Label("Geschiedenis", systemImage: "clock.arrow.circlepath")
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                                    .accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("evening-history")
                    }
                    .courtRowBackground()
                }

                Section {
                    Button { showsPremium = true } label: {
                        Label("Court Split Premium", systemImage: "star.circle")
                    }
                    NavigationLink("Privacybeleid") { PrivacyPolicyView() }
                }
                .courtRowBackground()
            }
            .courtListStyle()
            .navigationTitle("Groepen")
            .sheet(isPresented: $showsPremium) { PremiumView() }
            .navigationDestination(isPresented: $showsHistory) { EveningHistoryView() }
            .sheet(item: $editor) { route in
                GroupNameEditor(group: route.group) { name in
                    guard premium.isPremium else { return false }
                    if let group = route.group {
                        return saveChanges { group.name = name }
                    }
                    let group = RosterGroup(name: name)
                    guard saveChanges({ context.insert(group) }) else { return false }
                    select(group)
                    return true
                }
            }
            .alert("Groep verwijderen?", isPresented: Binding(
                get: { groupToDelete != nil },
                set: { if !$0 { groupToDelete = nil } }
            ), presenting: groupToDelete) { group in
                Button("Annuleer", role: .cancel) {}
                Button("Verwijder groep", role: .destructive) {
                    guard premium.isPremium else { return }
                    let wasActive = activeGroup?.id == group.id
                    do {
                        try EveningJournal(context: context).deleteGroup(group, at: .now)
                        if wasActive { select(nil) }
                    } catch {
                        showsSaveError = true
                    }
                }
            } message: { _ in
                Text("De spelers blijven beschikbaar om aan een andere groep te koppelen.")
            }
            .alert("Opslaan is niet gelukt", isPresented: $showsSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Probeer het opnieuw.")
            }
            .onChange(of: premium.isPremium) { _, isPremium in
                if !isPremium {
                    showsHistory = false
                    editor = nil
                    groupToDelete = nil
                }
            }
        }
    }

    private func groupRow(_ group: RosterGroup?) -> some View {
        let isSelected = group?.id == activeGroup?.id
        return Button {
            if group == nil || premium.isPremium { select(group) }
        } label: {
            HStack {
                if let group {
                    Text(group.name)
                } else {
                    Text("Standaardgroep")
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(.primary)
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(group.map { "group-\($0.name)" } ?? "default-group")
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

private struct GroupNameEditor: View {
    let group: RosterGroup?
    let save: (String) -> Bool

    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused: Bool
    @State private var name: String
    @State private var showsSaveError = false

    init(group: RosterGroup?, save: @escaping (String) -> Bool) {
        self.group = group
        self.save = save
        _name = State(initialValue: group?.name ?? "")
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Groepsnaam", text: $name)
                    .focused($nameFocused)
                    .accessibilityIdentifier("group-name")
            }
            .courtListStyle()
            .navigationTitle(group == nil ? LocalizedStringKey("Groep toevoegen") : "Naam wijzigen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuleer", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Bewaar") {
                        if save(trimmedName) { dismiss() } else { showsSaveError = true }
                    }
                    .disabled(trimmedName.isEmpty)
                    .accessibilityIdentifier("save-group")
                }
            }
            .onAppear { nameFocused = true }
            .alert("Opslaan is niet gelukt", isPresented: $showsSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Probeer het opnieuw.")
            }
        }
    }
}

private struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Court Split bewaart namen, niveaus, posities, groepen, je groepskeuze en gespeelde avonden met je oordelen en aanpassingen op dit apparaat. De app verstuurt deze gegevens niet naar de ontwikkelaar en gebruikt geen advertenties of analytics.")
                Text("Apple verwerkt aankopen en aankoopherstel via de App Store. Court Split ontvangt van Apple de aankoopstatus om Premium te activeren.")
                Text("Je kunt spelers en extra groepen in de app verwijderen. Avonden verwijder je met Premium onder Geschiedenis. Als je een speler verwijdert, verdwijnen diens gegevens ook uit bewaarde avonden. Verwijder de app om de lokale gegevens van het apparaat te wissen.")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Privacybeleid")
    }
}
