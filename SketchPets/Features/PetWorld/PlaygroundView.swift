import SpriteKit
import SwiftUI

struct PlaygroundView: View {
    @State private var scene = PlaygroundScene()
    @State private var destination: PlaygroundDestination?

    var body: some View {
        NavigationStack {
            SpriteView(scene: scene)
                .ignoresSafeArea()
                .onAppear {
                    scene.onSelectNode = { name in
                        destination = PlaygroundDestination(nodeName: name)
                    }
                }
                .navigationDestination(item: $destination) { destination in
                    switch destination {
                    case .carousel: CarouselGameView()
                    case .jumpRope: JumpRopeGameView()
                    case .sandbox: SandboxGameView()
                    }
                }
        }
    }
}

private enum PlaygroundDestination: String, Identifiable {
    case carousel, jumpRope, sandbox

    var id: String { rawValue }

    init?(nodeName: String) {
        self.init(rawValue: nodeName)
    }
}

#Preview {
    PlaygroundView()
}
