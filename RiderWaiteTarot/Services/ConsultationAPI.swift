import Foundation

private struct ConsultationSingleResponse: Codable {
    let consultation: ConsultationOrder
}

private struct ConsultationListResponse: Codable {
    let consultations: [ConsultationOrder]
}

private struct ConsultationErrorResponse: Codable {
    let error: String
}

/// 專屬付費占卜訂單 API 服務
final class ConsultationAPI {
    static let shared = ConsultationAPI()
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 20
        self.session = URLSession(configuration: config)
    }

    func createConsultation(
        token: String,
        transactionId: String,
        plan: ConsultationPlan,
        priceDisplay: String,
        question: String,
        backgroundNote: String
    ) async throws -> ConsultationOrder {
        guard let url = URL(string: "\(SalaAuthAPI.shared.baseURL)/api/consultations") else {
            throw SalaAuthError.invalidResponse
        }
        let body: [String: Any] = [
            "transactionId": transactionId,
            "productId": plan.productID,
            "planTitle": plan.title,
            "priceDisplay": priceDisplay,
            "cardCount": plan.cardCount,
            "question": question,
            "backgroundNote": backgroundNote
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let res = try await perform(request, as: ConsultationSingleResponse.self)
        return res.consultation
    }

    func fetchConsultations(token: String) async throws -> [ConsultationOrder] {
        guard let url = URL(string: "\(SalaAuthAPI.shared.baseURL)/api/consultations") else {
            throw SalaAuthError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let res = try await perform(request, as: ConsultationListResponse.self)
        return res.consultations
    }

    private func perform<T: Decodable>(_ request: URLRequest, as type: T.Type) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw SalaAuthError.networkUnavailable
        }
        guard let http = response as? HTTPURLResponse else {
            throw SalaAuthError.invalidResponse
        }
        if (200...299).contains(http.statusCode) {
            return try JSONDecoder().decode(T.self, from: data)
        }
        if let err = try? JSONDecoder().decode(ConsultationErrorResponse.self, from: data) {
            throw SalaAuthError.serverError(err.error)
        }
        throw SalaAuthError.serverError("伺服器錯誤（狀態碼 \(http.statusCode)）")
    }
}
