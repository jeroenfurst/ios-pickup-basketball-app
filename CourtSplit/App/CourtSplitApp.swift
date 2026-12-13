import SwiftData
import SwiftUI

@main
struct CourtSplitApp: App {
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
        store = try? ModelContainer(for: Player.self, configurations: configuration)
    }

    var body: some Scene {
        WindowGroup {
            if let store {
                CourtSplitTabs()
                    .modelContainer(store)
                    .tint(Theme.accent)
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
    enum Tab { case attendance, players }

    @State private var tab: Tab = .attendance

    var body: some View {
        TabView(selection: $tab) {
            AttendanceView(openPlayers: { tab = .players })
                .tabItem { Label("Indelen", systemImage: "person.2.fill") }
                .tag(Tab.attendance)

            PlayersView()
                .tabItem { Label("Spelers", systemImage: "person.crop.circle.fill") }
                .tag(Tab.players)
        }
    }
}
