import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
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
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
