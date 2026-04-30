import UIKit

enum AIError: LocalizedError {
    case imageEncodingFailed
    case badResponse(Int)
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .imageEncodingFailed: return "Could not encode the drawing."
        case .badResponse(let code): return "Server error (\(code))."
        case .decodingFailed: return "Could not read the server response."
        }
    }
}

actor AIService {
    static let shared = AIService()

    private let backendURL = URL(string: "https://sketchpets.onrender.com")!

    func generatePet(from image: UIImage) async throws -> GeneratedPet {
        guard let jpeg = image.jpegData(compressionQuality: 0.8) else {
            throw AIError.imageEncodingFailed
        }
        let base64 = jpeg.base64EncodedString()

        var request = URLRequest(url: backendURL.appendingPathComponent("/api/generate-pet"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["image": base64])

        let (data, response) = try await URLSession.shared.data(for: request)

        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw AIError.badResponse(http.statusCode)
        }

        guard let pet = try? JSONDecoder().decode(GeneratedPet.self, from: data) else {
            throw AIError.decodingFailed
        }
        return pet
    }

    func generateSprite(prompt: String) async -> URL? {
        return nil
    }
}
