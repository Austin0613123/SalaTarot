import Foundation

enum ConsultationPlan: String, CaseIterable, Identifiable {
    case singleReading = "com.austin0613.SalaTarot.single_reading"
    case spreadReading = "com.austin0613.SalaTarot.spread_reading"

    var id: String { rawValue }
    var productID: String { rawValue }

    var title: String {
        switch self {
        case .singleReading: return "單牌深度占卜"
        case .spreadReading: return "三張牌陣深度占卜"
        }
    }

    var fallbackPrice: String {
        switch self {
        case .singleReading: return "HK$38"
        case .spreadReading: return "HK$228"
        }
    }

    var cardCount: Int {
        switch self {
        case .singleReading: return 1
        case .spreadReading: return 3
        }
    }

    var summary: String {
        switch self {
        case .singleReading:
            return "聚焦單一明確提問・Sala 親抽 1 張韋特牌並提供精準解析"
        case .spreadReading:
            return "複雜感情／事業／抉擇・Sala 親抽三張牌陣深度文字或語音解答"
        }
    }

    var highlightTag: String {
        switch self {
        case .singleReading: return "快速解惑"
        case .spreadReading: return "人氣深度解析"
        }
    }
}

struct ConsultationDrawnCard: Codable, Hashable, Identifiable {
    var id: String { "\(positionTitle)_\(cardId)_\(isReversed)" }
    let cardId: String
    let isReversed: Bool
    let positionTitle: String
}

struct ConsultationOrder: Identifiable, Codable, Hashable {
    let id: Int
    let transactionId: String
    let productId: String
    let planTitle: String
    let priceDisplay: String
    let cardCount: Int
    let question: String
    let backgroundNote: String
    let status: String // "pending" | "answered"
    let drawnCards: [ConsultationDrawnCard]
    let salaReply: String
    let audioPath: String?
    let photoPath: String?
    let createdAt: String
    let answeredAt: String?

    var isAnswered: Bool {
        status == "answered"
    }

    var audioURL: URL? {
        guard let audioPath, !audioPath.isEmpty else { return nil }
        return URL(string: "\(SalaAuthAPI.shared.baseURL)\(audioPath)")
    }

    var photoURL: URL? {
        guard let photoPath, !photoPath.isEmpty else { return nil }
        return URL(string: "\(SalaAuthAPI.shared.baseURL)\(photoPath)")
    }

    var formattedCreatedDate: String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let date = iso.date(from: createdAt) ?? ISO8601DateFormatter().date(from: createdAt) ?? Date()
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hant_TW")
        df.dateFormat = "MM/dd HH:mm"
        return df.string(from: date)
    }
}
