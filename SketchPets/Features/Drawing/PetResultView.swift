import SwiftUI

struct PetResultView: View {
    let pet: GeneratedPet
    let drawing: UIImage
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var appState: AppState

    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                AsyncImage(url: URL(string: pet.spriteUrl)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .frame(width: 240, height: 240)
                    case .failure:
                        Image(systemName: "photo")
                            .font(.system(size: 80))
                            .foregroundStyle(.secondary)
                    default:
                        ProgressView()
                            .frame(width: 240, height: 240)
                    }
                }

                Text(pet.name)
                    .font(.largeTitle)
                    .bold()

                Text(pet.personality)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)

                if let error = errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Spacer()

                Button {
                    Task { await keepPet() }
                } label: {
                    if isSaving {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                    } else {
                        Text("Keep Pet")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isSaving)
                .padding(.bottom)
            }
            .padding()
            .navigationTitle("Meet Your Pet!")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Try Again") { dismiss() }
                }
            }
        }
    }

    private func keepPet() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await PetService.shared.savePet(drawing: drawing, pet: pet)
            appState.currentPet = pet
            appState.selectedTab = .home
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
