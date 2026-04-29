import SpriteKit
import SwiftUI

struct PetWorldView: View {
    var body: some View {
        NavigationStack {
            Text("Your pet world will live here.")
                .foregroundStyle(.secondary)
                .navigationTitle("World")
        }
    }
}

#Preview {
    PetWorldView()
}
