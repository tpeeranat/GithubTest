import SwiftUI

@main
struct TheLordOfTheSkeletonApp: App {
    @StateObject private var game = GameState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(game)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var game: GameState

    var body: some View {
        ZStack {
            Theme.background

            switch game.screen {
            case .title:
                TitleView()
            case .arena:
                if let engine = game.world {
                    ArenaView(engine: engine)
                }
            case .victory:
                VictoryView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: game.screen)
    }
}
