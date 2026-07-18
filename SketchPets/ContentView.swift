import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var showPlayground = false // TEMP: remove once Playground has a real tab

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
                ToolbarItem(placement: .topBarLeading) {
                    Button("Playground") {
                        showPlayground = true
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Log Out") {
                        Task { await AuthViewModel(appState: appState).signOut() }
                    }
                }
            }
            .sheet(isPresented: $showPlayground) {
                PlaygroundView()
                    .environmentObject(appState)
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
