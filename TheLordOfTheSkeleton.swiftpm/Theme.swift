import SwiftUI

// Dark purple, epic/heroic look for the whole game.
enum Theme {
    static let purpleDark = Color(red: 0.10, green: 0.03, blue: 0.18)
    static let purpleDeep = Color(red: 0.04, green: 0.01, blue: 0.09)
    static let purpleGlow = Color(red: 0.62, green: 0.36, blue: 1.00)
    static let gold = Color(red: 1.00, green: 0.83, blue: 0.35)
    static let hpGreen = Color(red: 0.30, green: 0.90, blue: 0.45)
    static let hpRed = Color(red: 0.95, green: 0.25, blue: 0.30)
    static let panel = Color.white.opacity(0.07)

    static var background: some View {
        LinearGradient(
            colors: [purpleDark, purpleDeep],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

// A rounded panel used everywhere in the UI.
struct PanelStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(Theme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Theme.purpleGlow.opacity(0.35), lineWidth: 1)
            )
    }
}

extension View {
    func panel() -> some View { modifier(PanelStyle()) }
}

// A labeled HP bar that turns red when health is low.
struct HPBar: View {
    let current: Int
    let max: Int
    var height: CGFloat = 14

    var fraction: CGFloat {
        guard max > 0 else { return 0 }
        return CGFloat(Swift.max(0, current)) / CGFloat(max)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.black.opacity(0.5))
                Capsule()
                    .fill(fraction > 0.3 ? Theme.hpGreen : Theme.hpRed)
                    .frame(width: geo.size.width * fraction)
                    .animation(.easeOut(duration: 0.25), value: fraction)
            }
        }
        .frame(height: height)
        .overlay(
            Text("\(Swift.max(0, current)) / \(max)")
                .font(.system(size: height - 3, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .shadow(radius: 2)
        )
    }
}
