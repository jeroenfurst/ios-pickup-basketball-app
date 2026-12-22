import SwiftUI

/// Schakelaars voor alle posities. Allround sluit de losse posities uit.
struct PositionPicker: View {
    @Binding var positions: Set<BasketballPosition>

    var body: some View {
        ForEach(BasketballPosition.allCases, id: \.self) { position in
            Toggle(position.title, isOn: Binding(
                get: { positions.contains(position) },
                set: { setPosition(position, isOn: $0) }
            ))
            .accessibilityIdentifier("position-\(position.rawValue)")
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
}
