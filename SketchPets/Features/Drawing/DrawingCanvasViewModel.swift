import PencilKit
import SwiftUI
import UIKit

@MainActor
final class DrawingCanvasViewModel: ObservableObject {
    @Published var canvasView = PKCanvasView()
    @Published var isGenerating = false
    @Published var errorMessage: String?
    @Published var generatedPet: GeneratedPet?
    @Published var drawingImage: UIImage?
    @Published var showResult = false

    func undo() {
        canvasView.undoManager?.undo()
    }

    func clearCanvas() {
        canvasView.drawing = PKDrawing()
    }

    func generatePet() async {
        guard !canvasView.drawing.strokes.isEmpty else {
            errorMessage = "Draw something first!"
            return
        }
        isGenerating = true
        defer { isGenerating = false }

        let image = canvasView.drawing.image(from: canvasView.bounds, scale: UIScreen.main.scale)
        do {
            generatedPet = try await AIService.shared.generatePet(from: image)
            drawingImage = image
            showResult = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
