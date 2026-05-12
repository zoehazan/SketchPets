import PencilKit
import SwiftUI

struct DrawingCanvasView: View {
    @StateObject private var viewModel = DrawingCanvasViewModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CanvasRepresentable(canvasView: $viewModel.canvasView)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding()

                toolbar
            }
            .navigationTitle("Draw Your Pet")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Error", isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK") { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(isPresented: $viewModel.showResult) {
                if let pet = viewModel.generatedPet, let drawing = viewModel.drawingImage {
                    PetResultView(pet: pet, drawing: drawing)
                }
            }
        }
    }

    private var toolbar: some View {
        HStack(spacing: 24) {
            Button(action: viewModel.undo) {
                Image(systemName: "arrow.uturn.backward")
            }

            Button(action: viewModel.clearCanvas) {
                Image(systemName: "trash")
            }

            Spacer()

            Button {
                Task { await viewModel.generatePet() }
            } label: {
                if viewModel.isGenerating {
                    ProgressView()
                } else {
                    Text("Generate Pet")
                        .bold()
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isGenerating)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }
}

#Preview {
    DrawingCanvasView()
}
