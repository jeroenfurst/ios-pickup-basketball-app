import SwiftUI

/// Toont op Indelen de avond die nog openstaat.
struct EveningCard: View {
    let evening: PlayedEvening
    let showTeams: () -> Void
    let review: () -> Void

    /// De app-taal, met de regio van het toestel als die bij dezelfde taal hoort.
    nonisolated static var appLocale: Locale {
        let app = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "nl")
        return Locale.current.language.languageCode == app.language.languageCode ? .current : app
    }

    nonisolated static func dateText(
        for date: Date,
        locale: Locale = appLocale,
        timeZone: TimeZone = .current
    ) -> String {
        date.formatted(
            Date.FormatStyle(locale: locale, timeZone: timeZone).weekday(.wide).day().month(.wide)
        )
    }

    nonisolated static func weekdayText(for date: Date) -> String {
        date.formatted(Date.FormatStyle(locale: appLocale).weekday(.wide))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Teams van \(Self.dateText(for: evening.startedAt))")
                .font(.system(.headline, design: .rounded, weight: .bold))
                .accessibilityIdentifier("evening-title")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { actions }
                VStack(spacing: 12) { actions }
            }
        }
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var actions: some View {
        Button("Bekijk teams", action: showTeams)
            .buttonStyle(CourtSecondaryButtonStyle())
            .accessibilityIdentifier("show-evening")
        Button("Terugblik", action: review)
            .buttonStyle(CourtPrimaryButtonStyle())
            .accessibilityIdentifier("review-evening")
    }
}

/// De bewaarde teams. Leest de avond zelf uit, zodat een wissel meteen zichtbaar is.
struct EveningTeamsView: View {
    let evening: PlayedEvening
    let swap: (UUID, UUID) -> Bool

    var body: some View {
        TeamResultView(teams: evening.snapshots, lockedIDs: evening.deletedPlayerIDs, swap: swap)
    }
}
