import SpriteKit
import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var scene = HomeScene()

    var body: some View {
        SpriteView(scene: scene)
            .ignoresSafeArea()
            .onAppear {
                scene.updatePet(appState.currentPet)
            }
            .onChange(of: appState.currentPet?.spriteUrl) { _, _ in
                scene.updatePet(appState.currentPet)
            }
    }
}

#Preview {
    HomeView()
        .environmentObject(AppState())
}
