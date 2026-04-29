import UIKit

actor AIService {
    static let shared = AIService()

    private let backendURL = URL(string: "https://your-backend.example.com")!

    func interpretSketch(_ image: UIImage) async {
        // TODO: encode image to base64, POST to Node.js backend,
        // which proxies to Claude Vision API and returns pet personality + sprite prompt.
    }

    func generateSprite(prompt: String) async -> URL? {
        // TODO: POST prompt to Node.js backend, which calls image generation API,
        // returns a URL to the generated sprite.
        return nil
    }
}
