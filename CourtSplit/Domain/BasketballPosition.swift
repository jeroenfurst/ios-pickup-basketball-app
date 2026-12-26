import Foundation

enum BasketballPosition: String, CaseIterable, Hashable {
    case pointGuard = "PG"
    case shootingGuard = "SG"
    case smallForward = "SF"
    case powerForward = "PF"
    case center = "C"
    case allround = "Allround"

    var title: String {
        switch self {
        case .pointGuard: String(localized: "PG · Point guard")
        case .shootingGuard: String(localized: "SG · Shooting guard")
        case .smallForward: String(localized: "SF · Small forward")
        case .powerForward: String(localized: "PF · Power forward")
        case .center: String(localized: "C · Center")
        case .allround: String(localized: "Allround")
        }
    }

    var role: Int? {
        switch self {
        case .pointGuard, .shootingGuard: 0
        case .smallForward: 1
        case .powerForward, .center: 2
        case .allround: nil
        }
    }

    /// Vaste volgorde, zodat dezelfde keuze altijd dezelfde codes geeft.
    static func codes(_ positions: Set<Self>) -> [String] {
        allCases.filter(positions.contains).map(\.rawValue)
    }

    static func positions(from codes: [String]) -> Set<Self> {
        Set(codes.compactMap { Self(rawValue: $0) })
    }

    static func summary(_ positions: Set<Self>) -> String {
        allCases.filter(positions.contains).map { position in
            position == .allround ? position.title : position.rawValue
        }.joined(separator: " · ")
    }
}
