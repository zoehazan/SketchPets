import PencilKit
import SwiftUI

@MainActor
final class DrawingCanvasViewModel: ObservableObject {
    @Published var canvasView = PKCanvasView()
    @Published var isGenerating = false
    @Published var errorMessage: String?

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
        await AIService.shared.interpretSketch(image)
    }
}
