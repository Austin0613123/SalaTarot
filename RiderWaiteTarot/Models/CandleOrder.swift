import Foundation

enum CandlePlan: String, CaseIterable, Identifiable {
    case single = "com.austin0613.SalaTarot.candle_single"
    case monthly = "com.austin0613.SalaTarot.candle_monthly"

    var id: String { rawValue }
    var productID: String { rawValue }

    var planType: String {
        switch self {
        case .single: return "single"
        case .monthly: return "monthly"
        }
    }

    var title: String {
        switch self {
        case .single: return "單月預約點蠟燭"
        case .monthly: return "每月固定守護訂閱"
        }
    }

    var fallbackPrice: String {
        switch self {
        case .single: return "HK$168"
        case .monthly: return "HK$138 / 月"
        }
    }

    var highlightTag: String {
        switch self {
        case .single: return "彈性單次預約"
        case .monthly: return "每月省 HK$30 · 固定保留名額"
        }
    }

    var summary: String {
        switch self {
        case .single:
            return "預約本期固定點燭儀式一次，含實拍燭火照與燭光能量解讀"
        case .monthly:
            return "每月自動保留固定點燭名額，可隨時更新當月願望並收藏月度燭光祝福卡"
        }
    }
}

enum CandleTheme: String, CaseIterable, Identifiable {
    case love = "愛情桃花"
    case wealth = "事業財運"
    case healing = "療癒淨化"
    case blessing = "貴人好運"
    case study = "學業考運"
    case other = "其他"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .love: return "heart.fill"
        case .wealth: return "sparkles"
        case .healing: return "leaf.fill"
        case .blessing: return "sun.max.fill"
        case .study: return "book.fill"
        case .other: return "pencil.line"
        }
    }
}

struct CandleSettings: Codable, Equatable {
    let nextRitualDate: String
    let ritualTitle: String
    let ritualNote: String
    let updatedAt: String
}

struct CandleOrder: Identifiable, Codable, Hashable {
    let id: Int
    let transactionId: String
    let productId: String
    let planType: String
    let planTitle: String
    let priceDisplay: String
    let theme: String
    let customTheme: String
    let wishText: String
    let ritualDate: String
    let status: String // "pending" | "lit"
    let salaNote: String
    let audioPath: String?
    let photoPath: String?
    let createdAt: String
    let completedAt: String?

    var isLit: Bool { status == "lit" }

    var displayTheme: String {
        if theme == "其他", !customTheme.isEmpty {
            return "其他：\(customTheme)"
        }
        return theme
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
