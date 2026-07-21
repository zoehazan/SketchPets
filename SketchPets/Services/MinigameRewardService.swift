import Foundation
import Supabase

// MARK: - High scores

final class HighScoreService {
    static let shared = HighScoreService()
    private init() {}

    private struct ScoreRow: Decodable {
        let high_score: Int
    }

    private struct IdRow: Decodable {
        let id: UUID
    }

    func fetchHighScore(userId: UUID, minigame: String) async -> Int {
        do {
            let rows: [ScoreRow] = try await supabase
                .from("high_scores")
                .select("high_score")
                .eq("user_id", value: userId)
                .eq("minigame", value: minigame)
                .execute()
                .value
            return rows.first?.high_score ?? 0
        } catch {
            return 0
        }
    }

    /// Inserts a `high_scores` row for this user/minigame if none exists, otherwise updates it in place.
    func updateHighScore(userId: UUID, minigame: String, newScore: Int) async throws {
        struct Payload: Encodable {
            let user_id: UUID
            let minigame: String
            let high_score: Int
            let updated_at: Date
        }
        let payload = Payload(user_id: userId, minigame: minigame, high_score: newScore, updated_at: Date())

        let existing: [IdRow] = try await supabase
            .from("high_scores")
            .select("id")
            .eq("user_id", value: userId)
            .eq("minigame", value: minigame)
            .execute()
            .value

        if let row = existing.first {
            try await supabase
                .from("high_scores")
                .update(payload)
                .eq("id", value: row.id)
                .execute()
        } else {
            try await supabase
                .from("high_scores")
                .insert(payload)
                .execute()
        }
    }
}

// MARK: - Wallet

final class WalletService {
    static let shared = WalletService()
    private init() {}

    private struct Row: Decodable {
        let id: UUID
        let balance: Int
    }

    func fetchBalance(userId: UUID) async -> Int {
        await fetchRow(userId: userId)?.balance ?? 0
    }

    private func fetchRow(userId: UUID) async -> Row? {
        let rows: [Row]? = try? await supabase
            .from("wallet")
            .select("id, balance")
            .eq("user_id", value: userId)
            .execute()
            .value
        return rows?.first
    }

    /// Adds `amount` coins to the user's wallet, creating the row if it doesn't exist yet. Returns the new balance.
    @discardableResult
    func addCoins(userId: UUID, amount: Int) async throws -> Int {
        if let row = await fetchRow(userId: userId) {
            let newBalance = row.balance + amount
            struct Payload: Encodable { let balance: Int }
            try await supabase
                .from("wallet")
                .update(Payload(balance: newBalance))
                .eq("id", value: row.id)
                .execute()
            return newBalance
        } else {
            struct Payload: Encodable { let user_id: UUID; let balance: Int }
            try await supabase
                .from("wallet")
                .insert(Payload(user_id: userId, balance: amount))
                .execute()
            return amount
        }
    }
}

// MARK: - Coin rewards

struct CoinRewardBreakdown {
    let tenJumpMilestones: Int
    let twentyFiveJumpMilestones: Int
    let beatHighScore: Bool

    var tenJumpCoins: Int { tenJumpMilestones * 5 }
    var twentyFiveJumpCoins: Int { twentyFiveJumpMilestones * 15 }
    var highScoreBonusCoins: Int { beatHighScore ? 50 : 0 }
    var total: Int { tenJumpCoins + twentyFiveJumpCoins + highScoreBonusCoins }
}

enum CoinReward {
    // +5 coins every 10 jumps, +15 bonus every 25 jumps, +50 bonus for beating your high score.
    static func calculate(score: Int, beatHighScore: Bool) -> CoinRewardBreakdown {
        CoinRewardBreakdown(
            tenJumpMilestones: score / 10,
            twentyFiveJumpMilestones: score / 25,
            beatHighScore: beatHighScore
        )
    }
}
