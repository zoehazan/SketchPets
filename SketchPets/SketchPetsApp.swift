import GoogleSignIn
import SwiftUI

@main
struct SketchPetsApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            Group {
                if appState.isAuthenticated {
                    ContentView()
                        .environmentObject(appState)
                } else {
                    AuthView(appState: appState)
                        .environmentObject(appState)
                }
            }
            .task {
                // Configure Google Sign In
                GIDSignIn.sharedInstance.configuration = GIDConfiguration(
                    clientID: "220526410197-gsv0dtuidl7gteo6lhroe90bsb3n3b2d.apps.googleusercontent.com"
                )
                // Check for an existing Supabase session on every launch.
                let viewModel = AuthViewModel(appState: appState)
                await viewModel.checkExistingSession()
            }
            .onOpenURL { url in
                GIDSignIn.sharedInstance.handle(url)
            }
        }
    }
}
