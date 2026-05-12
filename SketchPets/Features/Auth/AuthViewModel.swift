import Foundation
import GoogleSignIn

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let appState: AppState

    init(appState: AppState) {
        self.appState = appState
    }

    // MARK: - Session check

    func checkExistingSession() async {
        guard supabase.auth.currentSession != nil else { return }
        await appState.loadPet()
        appState.isAuthenticated = true
        appState.playWelcomeBack()
    }

    // MARK: - Sign out

    func signOut() async {
        await perform {
            try await supabase.auth.signOut()
            self.appState.isAuthenticated = false
            self.appState.currentPet = nil
            self.appState.selectedTab = .home
        }
    }

    // MARK: - Email / Password

    func signIn(email: String, password: String) async {
        guard validate(email: email, password: password) else { return }
        await perform {
            try await supabase.auth.signIn(email: email, password: password)
            await self.appState.loadPet()
            self.appState.isAuthenticated = true
            self.appState.playWelcomeBack()
        }
    }

    func signUp(email: String, password: String, confirmPassword: String) async {
        guard validate(email: email, password: password) else { return }
        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return
        }
        await perform {
            let response = try await supabase.auth.signUp(email: email, password: password)
            if response.session != nil {
                self.appState.isAuthenticated = true
            } else {
                self.errorMessage = "Check your email to confirm your account before signing in."
            }
        }
    }

    // MARK: - Sign in with Google

    func signInWithGoogle() async {
        guard let rootVC = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow })?.rootViewController
        else {
            errorMessage = "Could not find root view controller."
            return
        }

        await perform {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootVC)
            guard let idToken = result.user.idToken?.tokenString else {
                throw NSError(
                    domain: "GoogleSignIn", code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "No ID token returned from Google."]
                )
            }
            try await supabase.auth.signInWithIdToken(credentials: .init(
                provider: .google,
                idToken: idToken,
                accessToken: result.user.accessToken.tokenString
            ))
            await self.appState.loadPet()
            self.appState.isAuthenticated = true
            self.appState.playWelcomeBack()
        }
    }

    // MARK: - Helpers

    private func validate(email: String, password: String) -> Bool {
        guard !email.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "Please enter your email."
            return false
        }
        guard !password.isEmpty else {
            errorMessage = "Please enter your password."
            return false
        }
        return true
    }

    private func perform(_ action: @escaping () async throws -> Void) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            try await action()
        } catch {
            errorMessage = friendlyMessage(for: error)
        }
    }

    private func friendlyMessage(for error: Error) -> String {
        let raw = error.localizedDescription.lowercased()
        if raw.contains("invalid login credentials") { return "Incorrect email or password." }
        if raw.contains("already registered")        { return "An account with this email already exists." }
        if raw.contains("password should be")        { return "Password must be at least 6 characters." }
        if raw.contains("invalid format")            { return "Please enter a valid email address." }
        if raw.contains("network")                   { return "Network error. Check your connection and try again." }
        if raw.contains("cancelled")                 { return "" } // user cancelled — no message needed
        return error.localizedDescription
    }


}
