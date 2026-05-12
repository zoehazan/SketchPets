import SpriteKit
import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var scene = HomeScene()

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
            .onAppear {
                scene.updatePet(appState.currentPet, accessToken: appState.accessToken)
            }
            .onChange(of: appState.currentPet?.spriteUrl) { _, _ in
                scene.updatePet(appState.currentPet, accessToken: appState.accessToken)
            }
    }
}

#Preview {
    HomeView()
        .environmentObject(AppState())
}
