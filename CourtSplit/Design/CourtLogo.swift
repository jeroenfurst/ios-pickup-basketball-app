import SwiftUI

/// Het Court Split-logo: een basketbal, in het midden gesplitst in twee teamkleuren.
/// De geometrie volgt scripts/make_app_icon.py; pas beide samen aan.
struct CourtLogoMark: View {
    var left: Color = Theme.orange
    var right: Color = Theme.blue
    var seam: Color = Theme.ink

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                HStack(spacing: 0) {
                    left
                    right
                }
                BallSeams()
                    .stroke(seam, style: StrokeStyle(lineWidth: side * 0.5 * BallSeams.widthRatio, lineCap: .round, lineJoin: .round))
            }
            .frame(width: side, height: side)
            .clipShape(Circle())
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// De naden van de bal: een verticale en horizontale lijn plus twee zijbogen.
struct BallSeams: Shape {
    static let widthRatio: CGFloat = 0.085
    private static let arcOffset: CGFloat = 1.35
    private static let arcRadius: CGFloat = 0.9

    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()

        path.move(to: CGPoint(x: center.x, y: center.y - radius))
        path.addLine(to: CGPoint(x: center.x, y: center.y + radius))
        path.move(to: CGPoint(x: center.x - radius, y: center.y))
        path.addLine(to: CGPoint(x: center.x + radius, y: center.y))

        let offset = Self.arcOffset * radius
        let arcRadius = Self.arcRadius * radius
        let crossX = (offset * offset + radius * radius - arcRadius * arcRadius) / (2 * offset)
        let crossY = (radius * radius - crossX * crossX).squareRoot()
        let half = atan2(crossY, offset - crossX)
        let steps = 48

        for side in [CGFloat(-1), CGFloat(1)] {
            for step in 0...steps {
                let t = -half + 2 * half * CGFloat(step) / CGFloat(steps)
                let dx = arcRadius * cos(t)
                let point = CGPoint(
                    x: center.x + side * (offset - dx),
                    y: center.y + arcRadius * sin(t)
                )
                if step == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
        }
        return path
    }
}
