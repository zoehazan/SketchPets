import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentPet: GeneratedPet?
    @Published var selectedTab: Tab = .draw

    enum Tab {
        case draw, home, shop
    }
}
