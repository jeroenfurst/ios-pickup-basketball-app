import SwiftData
import SwiftUI

@main
struct CourtSplitApp: App {
    @State private var premium = PremiumStore()
    @Environment(\.scenePhase) private var scenePhase
    private let store: ModelContainer?

    init() {
        let configuration: ModelConfiguration
        #if DEBUG
        if let testStore = ProcessInfo.processInfo.environment["COURT_SPLIT_TEST_STORE"],
           let storeID = UUID(uuidString: testStore) {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(storeID).store")
            configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(cloudKitDatabase: .none)
        }
        #else
        configuration = ModelConfiguration(cloudKitDatabase: .none)
        #endif
        store = try? ModelContainer(for: Player.self, RosterGroup.self, configurations: configuration)
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["COURT_SPLIT_REVIEW_SCREENSHOTS"] == "1",
           ProcessInfo.processInfo.environment["COURT_SPLIT_TEST_STORE"] != nil,
           let context = store?.mainContext {
            let names = ["Ari Visser", "Bo Jansen", "Eva de Wit", "Jules Smit", "Mila Bakker", "Noa van Dijk", "Sam Meijer", "Tess Vos"]
            for (index, name) in names.enumerated() {
                let position = BasketballPosition.allCases[index % 5]
                context.insert(Player(name: name, rating: 2 + index % 4, positions: [position]))
            }
            try? context.save()
        }
        #endif

    }

    var body: some Scene {
        WindowGroup {
            if let store {
                CourtSplitTabs()
                    .modelContainer(store)
                    .environment(premium)
                    .tint(Theme.accent)
                    .task { await premium.observeTransactions() }
                    .task(id: scenePhase) {
                        if scenePhase == .active { await premium.refreshEntitlement() }
                    }
            } else {
                ContentUnavailableView(
                    "Spelerslijst onbeschikbaar",
                    systemImage: "externaldrive.badge.exclamationmark",
                    description: Text("Sluit Court Split en open de app opnieuw.")
                )
            }
        }
    }
}

private struct CourtSplitTabs: View {
    enum Tab { case attendance, players, groups }

    @Environment(PremiumStore.self) private var premium
    @Query(sort: \RosterGroup.name) private var groups: [RosterGroup]
    @AppStorage("selectedRosterGroupID") private var selectedGroupID = ""
    @State private var tab: Tab = .attendance
    #if DEBUG && targetEnvironment(simulator)
    @State private var reviewPremium = false
    #endif


    private var activeGroup: RosterGroup? {
        guard premium.isPremium else { return nil }
        return groups.first { $0.id.uuidString == selectedGroupID }
    }

    var body: some View {
        TabView(selection: $tab) {
            AttendanceView(group: activeGroup, openPlayers: { tab = .players }, openGroups: { tab = .groups })
                .id(activeGroup?.id)
                .tabItem { Label("Indelen", systemImage: "person.2.fill") }
                .tag(Tab.attendance)

            PlayersView(group: activeGroup, openGroups: { tab = .groups })
                .id(activeGroup?.id)
                .tabItem { Label("Spelers", systemImage: "person.crop.circle.fill") }
                .tag(Tab.players)

            GroupsView(groups: groups, activeGroup: activeGroup) { group in
                selectedGroupID = group?.id.uuidString ?? ""
            }
            .tabItem { Label("Groepen", systemImage: "person.3.fill") }
            .tag(Tab.groups)
        }
        #if DEBUG && targetEnvironment(simulator)
        .onAppear {
            let environment = ProcessInfo.processInfo.environment
            guard environment["COURT_SPLIT_REVIEW_SCREENSHOTS"] == "1" else { return }
            if environment["COURT_SPLIT_REVIEW_SCREEN"] == "players" {
                tab = .players
            } else if environment["COURT_SPLIT_REVIEW_SCREEN"] == "premium" {
                tab = .groups
                reviewPremium = true
            }
        }
        .sheet(isPresented: $reviewPremium) { PremiumView() }
        #endif
    }
}
