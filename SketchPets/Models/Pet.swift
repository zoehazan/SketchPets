import Foundation

struct Pet: Identifiable, Codable {
    let id: String
    var name: String
    var personality: String
    var spriteURL: URL?
    var ownerId: String
    var createdAt: Date
}
