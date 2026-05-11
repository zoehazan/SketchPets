import SwiftUI

struct AuthView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel: AuthViewModel

    @State private var email = ""
    @State private var password = ""
    @State private var showSignUp = false

    init(appState: AppState) {
        _viewModel = StateObject(wrappedValue: AuthViewModel(appState: appState))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Spacer()
                Text("SketchPets")
                    .font(.largeTitle)
                    .bold()

                TextField("Email", text: $email)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .textContentType(.emailAddress)
                    .textFieldStyle(.roundedBorder)

                SecureField("Password", text: $password)
                    .textContentType(.password)
                    .textFieldStyle(.roundedBorder)

                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                }

                Button {
                    Task { await viewModel.signIn(email: email, password: password) }
                } label: {
                    if viewModel.isLoading {
                        ProgressView()
                    } else {
                        Text("Sign In")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isLoading)

                Divider()

                Button {
                    Task { await viewModel.signInWithGoogle() }
                } label: {
                    Text("Sign in with Google")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Divider()

                NavigationLink("Create an account", destination: SignUpView(appState: appState))
                Spacer()
            }
            .padding()
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
