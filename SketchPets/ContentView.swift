import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        NavigationStack {
            TabView(selection: $appState.selectedTab) {
                DrawingCanvasView()
                    .tabItem { Label("Draw", systemImage: "pencil.tip") }
                    .tag(AppState.Tab.draw)

                HomeView()
                    .tabItem { Label("Home", systemImage: "house") }
                    .tag(AppState.Tab.home)

                ShopView()
                    .tabItem { Label("Shop", systemImage: "storefront") }
                    .tag(AppState.Tab.shop)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Log Out") {
                        Task { await AuthViewModel(appState: appState).signOut() }
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
