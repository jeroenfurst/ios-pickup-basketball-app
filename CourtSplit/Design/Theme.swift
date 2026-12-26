import SwiftUI
import UIKit

/// Huisstijl van Court Split: warme basketbaloranje, teamblauw en een diepe marineblauwe nacht.
enum Theme {
    static let orange = Color(hex: 0xF58A3C)
    static let blue = Color(hex: 0x4FA3C7)

    /// Donkere inkt voor tekst op felle vlakken (oranje, teamkleuren).
    static let ink = Color(hex: 0x14181F)

    static let background = Color(light: 0xF4F1EA, dark: 0x14181F)
    static let card = Color(light: 0xFFFFFF, dark: 0x1E252F)
    static let separator = Color(light: 0xE6E1D6, dark: 0x2D3643)

    /// Tint voor tekst en iconen op de achtergrond (voldoende contrast in licht en donker).
    static let accent = Color(light: 0xC2540A, dark: 0xF58A3C)

    /// Kleuren voor de acht ondersteunde teams.
    static let teamColors: [Color] = [
        orange,
        blue,
        Color(hex: 0x6BBF8A),
        Color(hex: 0x9D8CE0),
        Color(hex: 0xE87FA3),
        Color(hex: 0xE8C547),
        Color(hex: 0x5CC5BA),
        Color(hex: 0xD6A778),
    ]

    static func teamColor(_ index: Int) -> Color {
        teamColors[((index % teamColors.count) + teamColors.count) % teamColors.count]
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

// MARK: - Componenten

/// Ronde avatar met de initialen van een speler.
struct PlayerAvatar: View {
    let name: String
    var color: Color = Theme.orange
    var size: CGFloat = 36
    var foreground: Color = Theme.ink

    nonisolated static func initials(for name: String) -> String {
        let parts = name.split(whereSeparator: \.isWhitespace)
        guard let first = parts.first?.first else { return "?" }
        let last = parts.count > 1 ? parts.last?.first : nil
        let letters = String(first) + (last.map { String($0) } ?? "")
        return letters.uppercased()
    }

    var body: some View {
        Text(verbatim: Self.initials(for: name))
            .font(.system(size: size * 0.44, weight: .bold, design: .rounded))
            .foregroundStyle(foreground)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, size * 0.08)
            .frame(width: size, height: size)
            .background(color, in: Circle())
            .accessibilityHidden(true)
    }
}

/// Vijf stippen die het niveau van een speler tonen.
struct RatingDots: View {
    let level: SkillLevel

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { value in
                Circle()
                    .fill(value <= level.rating ? Theme.orange : Theme.separator)
                    .overlay {
                        if level.hasHalf && value == level.rating + 1 {
                            Circle().trim(from: 0.25, to: 0.75).fill(Theme.orange)
                        }
                    }
                    .frame(width: 8, height: 8)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Niveau \(level.text) van 5"))
    }
}

/// Hoofdknop: oranje capsule met donkere tekst.
struct CourtPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(isEnabled ? Theme.ink : Color.secondary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                Capsule().fill(isEnabled ? Theme.orange : Theme.separator)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Tweede knop: omrande capsule in de accentkleur.
struct CourtSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.accent)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Capsule().fill(Theme.card))
            .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.5), lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

extension View {
    /// Zet een lijst of formulier op de huisstijlachtergrond met kaartvormige rijen.
    func courtListStyle() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(Theme.background.ignoresSafeArea())
    }

    func courtRowBackground() -> some View {
        listRowBackground(Theme.card)
            .listRowSeparatorTint(Theme.separator)
    }
}

/// Logo met woordmerk voor in de navigatiebalk.
struct CourtWordmark: View {
    var body: some View {
        HStack(spacing: 8) {
            CourtLogoMark()
                .frame(width: 26, height: 26)
            Text(verbatim: "Court Split")
                .font(.system(.headline, design: .rounded, weight: .heavy))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Court Split"))
    }
}
