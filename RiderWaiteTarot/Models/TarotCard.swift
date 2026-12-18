import Foundation

enum ArcanaType: String, Codable, CaseIterable {
    case major
    case minor
}

enum TarotSuit: String, Codable, CaseIterable {
    case none
    case wands
    case cups
    case swords
    case pentacles

    var displayName: String {
        switch self {
        case .none: return "大阿爾克那"
        case .wands: return "權杖"
        case .cups: return "聖杯"
        case .swords: return "寶劍"
        case .pentacles: return "星幣"
        }
    }
}

struct TarotOrientationMeaning: Codable, Hashable {
    let keywords: [String]
    let summary: String
    let dailyFortune: String
    let love: String
    let career: String
    let wealth: String
    let advice: String
    let fortuneRatings: FortuneRatings
    let luckyColor: String
    let luckyMindset: String
}

struct FortuneRatings: Codable, Hashable {
    let overall: Int
    let love: Int
    let career: Int
    let wealth: Int
    let mind: Int
}

struct TarotCard: Identifiable, Codable, Hashable {
    let id: String
    let number: Int
    let romanNumeral: String
    let nameZH: String
    let nameEN: String
    let arcana: ArcanaType
    let suit: TarotSuit
    let element: String
    let imageName: String
    let symbolism: String
    let upright: TarotOrientationMeaning
    let reversed: TarotOrientationMeaning

    var displayTitle: String {
        if arcana == .major {
            return "\(romanNumeral) \(nameZH)"
        }
        return nameZH
    }

    func meaning(isReversed: Bool) -> TarotOrientationMeaning {
        isReversed ? reversed : upright
    }
}

struct DrawnTarotCard: Identifiable, Codable, Hashable {
    let id: UUID
    let card: TarotCard
    let isReversed: Bool
    let positionTitle: String?
    let positionSubtitle: String?

    init(
        id: UUID = UUID(),
        card: TarotCard,
        isReversed: Bool,
        positionTitle: String? = nil,
        positionSubtitle: String? = nil
    ) {
        self.id = id
        self.card = card
        self.isReversed = isReversed
        self.positionTitle = positionTitle
        self.positionSubtitle = positionSubtitle
    }

    var orientationLabel: String {
        isReversed ? "逆位" : "正位"
    }

    var activeMeaning: TarotOrientationMeaning {
        card.meaning(isReversed: isReversed)
    }
}
