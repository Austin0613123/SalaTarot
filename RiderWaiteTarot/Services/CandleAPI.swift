import Foundation

final class CandleAPI {
    static let shared = CandleAPI()
    private init() {}

    private var baseURL: String { SalaAuthAPI.shared.baseURL }

    private struct SettingsResponse: Decodable {
        let settings: CandleSettings
    }

    private struct SingleCandleResponse: Decodable {
        let candle: CandleOrder
    }

    private struct CandleListResponse: Decodable {
        let candles: [CandleOrder]
    }

    private struct ErrorResponse: Decodable {
        let error: String
    }

    func fetchSettings() async throws -> CandleSettings {
        guard let url = URL(string: "\(baseURL)/api/candles/settings") else {
            throw SalaAuthError.invalidResponse
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 8
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw SalaAuthError.serverError("無法取得本月點燭日期")
        }
        return try JSONDecoder().decode(SettingsResponse.self, from: data).settings
    }

    func createCandleOrder(
        token: String,
        transactionId: String,
        plan: CandlePlan,
        priceDisplay: String,
        theme: String,
        customTheme: String,
        wishText: String
    ) async throws -> CandleOrder {
        guard let url = URL(string: "\(baseURL)/api/candles") else {
            throw SalaAuthError.invalidResponse
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 15
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "transactionId": transactionId,
            "productId": plan.productID,
            "planType": plan.planType,
            "planTitle": plan.title,
            "priceDisplay": priceDisplay,
            "theme": theme,
            "customTheme": customTheme,
            "wishText": wishText
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw SalaAuthError.networkUnavailable
        }
        if !(200...299).contains(http.statusCode) {
            if let err = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw SalaAuthError.serverError(err.error)
            }
            throw SalaAuthError.serverError("建立點蠟燭預約失敗（\(http.statusCode)）")
        }
        return try JSONDecoder().decode(SingleCandleResponse.self, from: data).candle
    }

    func fetchMyCandles(token: String) async throws -> [CandleOrder] {
        guard let url = URL(string: "\(baseURL)/api/candles") else {
            throw SalaAuthError.invalidResponse
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 12
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw SalaAuthError.serverError("無法讀取點蠟燭紀錄")
        }
        return try JSONDecoder().decode(CandleListResponse.self, from: data).candles
    }
}

/// 追蹤主頁紅點提醒：Sala 是否已回覆親算訂單或點亮本月許願蠟燭
@MainActor
final class SalaInboxBadgeStore: ObservableObject {
    static let shared = SalaInboxBadgeStore()

    @Published private(set) var unreadConsultationCount: Int = 0
    @Published private(set) var unreadCandleCount: Int = 0
    @Published private(set) var nextCandleDate: String = "每月固定一次"

    private let readConsultKey = "sala_read_consultation_ids_v1"
    private let readCandleKey = "sala_read_candle_ids_v1"

    private init() {}

    func isConsultationOpened(_ id: Int) -> Bool {
        Set(UserDefaults.standard.array(forKey: readConsultKey) as? [Int] ?? []).contains(id)
    }

    func markConsultationOpened(_ id: Int) {
        var ids = Set(UserDefaults.standard.array(forKey: readConsultKey) as? [Int] ?? [])
        ids.insert(id)
        UserDefaults.standard.set(Array(ids), forKey: readConsultKey)
        if unreadConsultationCount > 0 {
            unreadConsultationCount -= 1
        }
    }

    func isCandleOpened(_ id: Int) -> Bool {
        Set(UserDefaults.standard.array(forKey: readCandleKey) as? [Int] ?? []).contains(id)
    }

    func markCandleOpened(_ id: Int) {
        var ids = Set(UserDefaults.standard.array(forKey: readCandleKey) as? [Int] ?? [])
        ids.insert(id)
        UserDefaults.standard.set(Array(ids), forKey: readCandleKey)
        if unreadCandleCount > 0 {
            unreadCandleCount -= 1
        }
    }

    func refresh(token: String?) async {
        if let settings = try? await CandleAPI.shared.fetchSettings() {
            nextCandleDate = settings.nextRitualDate
        }
        guard let token, !token.isEmpty else {
            unreadConsultationCount = 0
            unreadCandleCount = 0
            return
        }

        if let orders = try? await ConsultationAPI.shared.fetchConsultations(token: token) {
            let readSet = Set(UserDefaults.standard.array(forKey: readConsultKey) as? [Int] ?? [])
            unreadConsultationCount = orders.filter { $0.isAnswered && !readSet.contains($0.id) }.count
            // 同時把 Sala 親抽的牌也解鎖進用戶的「78 張牌靈圖鑑」
            let salaCardIDs = orders.flatMap { $0.drawnCards.map(\.cardId) }
            ReadingStorage.shared.unlockTarotCards(salaCardIDs)
        }

        if let candles = try? await CandleAPI.shared.fetchMyCandles(token: token) {
            let readSet = Set(UserDefaults.standard.array(forKey: readCandleKey) as? [Int] ?? [])
            unreadCandleCount = candles.filter { $0.isLit && !readSet.contains($0.id) }.count
        }
    }
}
