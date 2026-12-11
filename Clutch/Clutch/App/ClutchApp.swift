import SwiftUI

@main
struct ClutchApp: App {
    @State private var favoritesStore: FavoritesStore
    @State private var dashboardViewModel: DashboardViewModel

    init() {
        let store = FavoritesStore()
        _favoritesStore = State(initialValue: store)
        _dashboardViewModel = State(
            initialValue: DashboardViewModel(
                favoritesStore: store,
                espnClient: ESPNClient()
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            DashboardView(
                viewModel: dashboardViewModel,
                favoritesStore: favoritesStore
            )
            .background(ClutchTheme.background.ignoresSafeArea())
            .tint(.white)
            .preferredColorScheme(.dark)
        }
    }
}
