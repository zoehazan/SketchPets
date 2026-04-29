import Foundation

enum ShopItemCategory: String, Codable, CaseIterable {
    case food, furniture, accessory, toy
}

struct ShopItem: Identifiable, Codable {
    let id: String
    var name: String
    var category: ShopItemCategory
    var price: Int
    var imageURL: URL?
    var authorId: String
    var createdAt: Date
}
