import SwiftUI

struct PetResultView: View {
    let pet: GeneratedPet
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var appState: AppState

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

                Spacer()

                Button("Keep Pet") {
                    appState.currentPet = pet
                    appState.selectedTab = .home
                    // TODO: save to Firestore
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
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
}
