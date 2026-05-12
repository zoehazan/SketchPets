import AVFoundation
import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentPet: GeneratedPet?
    @Published var selectedTab: Tab = .home

    private(set) var accessToken: String?
    private var audioPlayer: AVAudioPlayer?

    enum Tab {
        case draw, home, shop
    }

    func loadPet() async {
        guard let session = try? await supabase.auth.session else { return }
        accessToken = session.accessToken
        if let pet = await PetService.shared.loadCurrentPet(
            accessToken: session.accessToken,
            userId: session.user.id.uuidString.lowercased()
        ) {
            currentPet = pet
        }
    }

    func playWelcomeBack() {
        guard let url = Bundle.main.url(forResource: "welcome_back", withExtension: "mp3") else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        audioPlayer = try? AVAudioPlayer(contentsOf: url)
        audioPlayer?.play()
    }
}
