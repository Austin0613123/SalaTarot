import Foundation

enum WorryMood: String, Codable, CaseIterable, Identifiable {
    case lost = "方向迷惘"
    case stressed = "壓力疲憊"
    case relationship = "人際關係"
    case love = "感情困擾"
    case selfDoubt = "自我懷疑"
    case decision = "選擇困難"
    case open = "只想聽聽指引"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .lost: return "safari"
        case .stressed: return "cloud.rain"
        case .relationship: return "person.2"
        case .love: return "heart"
        case .selfDoubt: return "sparkles"
        case .decision: return "arrow.triangle.branch"
        case .open: return "sun.max"
        }
    }

    var preferredThemes: [String] {
        switch self {
        case .lost: return ["clarity", "renewal", "courage"]
        case .stressed: return ["healing", "peace", "release"]
        case .relationship: return ["love", "release", "protection"]
        case .love: return ["love", "healing", "peace"]
        case .selfDoubt: return ["courage", "protection", "love"]
        case .decision: return ["clarity", "courage", "renewal"]
        case .open: return ["healing", "courage", "clarity", "peace", "love", "release", "protection", "renewal"]
        }
    }
}

struct AngelCard: Identifiable, Codable, Hashable {
    let id: String
    let number: Int
    let titleZH: String
    let titleEN: String
    let theme: String
    let imageName: String
    let angelName: String
    let affirmation: String
    let guidance: String
    let smallAction: String
    let keywords: [String]
}
