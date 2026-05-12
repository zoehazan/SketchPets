import Foundation
import UIKit

private let supabaseRESTURL = "https://zgyssahkmumjkcukzrzt.supabase.co/rest/v1"
private let supabaseStorageURL = "https://zgyssahkmumjkcukzrzt.supabase.co/storage/v1"

final class PetService {
    static let shared = PetService()

    func savePet(drawing: UIImage, pet: GeneratedPet) async throws {
        let session = try await supabase.auth.session
        let userId = session.user.id
        let accessToken = session.accessToken
        let userPrefix = userId.uuidString.lowercased()

        guard let drawingData = drawing.pngData() else {
            throw PetServiceError.invalidImage
        }

        // Upload drawing
        let drawingPath = "\(userPrefix)/drawing_\(UUID().uuidString.lowercased()).png"
        let drawingUrl = try await uploadFile(data: drawingData, path: drawingPath, contentType: "image/png", accessToken: accessToken)

        // Download sprite from DALL-E and re-upload to storage so the URL never expires
        let persistentSpriteUrl: String
        if let spriteURL = URL(string: pet.spriteUrl),
           let (spriteData, _) = try? await URLSession.shared.data(from: spriteURL),
           !spriteData.isEmpty {
            let spritePath = "\(userPrefix)/sprite_\(UUID().uuidString.lowercased()).png"
            persistentSpriteUrl = try await uploadFile(data: spriteData, path: spritePath, contentType: "image/png", accessToken: accessToken)
        } else {
            persistentSpriteUrl = drawingUrl
        }

        // Insert row
        var request = URLRequest(url: URL(string: "\(supabaseRESTURL)/pets")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        request.httpBody = try JSONEncoder().encode([
            "user_id": userPrefix,
            "name": pet.name,
            "personality": pet.personality,
            "drawing_url": drawingUrl,
            "sprite_url": persistentSpriteUrl
        ])

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw PetServiceError.insertFailed(String(data: data, encoding: .utf8) ?? "unknown")
        }
    }

    private func uploadFile(data: Data, path: String, contentType: String, accessToken: String) async throws -> String {
        var req = URLRequest(url: URL(string: "\(supabaseStorageURL)/object/pet-drawings/\(path)")!)
        req.httpMethod = "POST"
        req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        req.setValue(supabaseAnonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.httpBody = data
        let (resData, res) = try await URLSession.shared.data(for: req)
        if let http = res as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw PetServiceError.uploadFailed(String(data: resData, encoding: .utf8) ?? "unknown")
        }
        return "\(supabaseStorageURL)/object/pet-drawings/\(path)"
    }

    func loadCurrentPet(accessToken: String, userId: String) async -> GeneratedPet? {
        guard var components = URLComponents(string: "\(supabaseRESTURL)/pets") else { return nil }
        components.queryItems = [
            URLQueryItem(name: "user_id", value: "eq.\(userId)"),
            URLQueryItem(name: "order", value: "created_at.desc"),
            URLQueryItem(name: "limit", value: "1")
        ]
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(supabaseAnonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")

        guard let (data, response) = try? await URLSession.shared.data(for: request) else {
            print("[PetService] loadCurrentPet: network request failed")
            return nil
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        let body = String(data: data, encoding: .utf8) ?? "<unreadable>"
        print("[PetService] loadCurrentPet: status=\(status) body=\(body)")

        guard let records = try? JSONDecoder().decode([PetRecord].self, from: data) else {
            print("[PetService] loadCurrentPet: JSON decode failed")
            return nil
        }
        guard let record = records.first else {
            print("[PetService] loadCurrentPet: no records found for userId=\(userId)")
            return nil
        }
        let spriteUrl = record.sprite_url ?? record.drawing_url ?? ""
        print("[PetService] loadCurrentPet: found pet '\(record.name)' spriteUrl=\(spriteUrl)")
        return GeneratedPet(
            name: record.name,
            personality: record.personality,
            spriteUrl: spriteUrl
        )
    }
}

private struct PetRecord: Decodable {
    let name: String
    let personality: String
    let sprite_url: String?
    let drawing_url: String?
}

enum PetServiceError: LocalizedError {
    case invalidImage
    case uploadFailed(String)
    case insertFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidImage:         return "Could not process the drawing."
        case .uploadFailed(let m):  return "Upload failed: \(m)"
        case .insertFailed(let m):  return "Insert failed: \(m)"
        }
    }
}
