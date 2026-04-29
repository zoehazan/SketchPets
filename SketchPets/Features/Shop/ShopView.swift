import SwiftUI

struct ShopView: View {
    var body: some View {
        NavigationStack {
            Text("Community Shop coming soon.")
                .foregroundStyle(.secondary)
                .navigationTitle("Shop")
        }
    }
}

#Preview {
    ShopView()
}
