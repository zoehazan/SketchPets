import Foundation

// Wraps Firebase Auth + Firestore interactions.
// Add FirebaseSDK via Swift Package Manager before using.
actor FirebaseService {
    static let shared = FirebaseService()

    func signInAnonymously() async throws {
        // TODO: FirebaseAuth.auth().signInAnonymously()
    }

    func savePet(_ pet: Pet) async throws {
        // TODO: Firestore().collection("pets").document(pet.id).setData(...)
    }

    func fetchShopItems(category: ShopItemCategory?) async throws -> [ShopItem] {
        // TODO: Firestore query with optional category filter
        return []
    }

    func publishShopItem(_ item: ShopItem) async throws {
        // TODO: Firestore().collection("shopItems").document(item.id).setData(...)
    }
}
