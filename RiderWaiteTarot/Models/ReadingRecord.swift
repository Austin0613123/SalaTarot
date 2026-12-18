import Foundation

enum ReadingCategory: String, Codable {
    case dailyFortune = "每日運勢"
    case questionReading = "問題占卜"
    case angelGuidance = "天使建議牌"
}

struct ReadingRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let date: Date
    let category: ReadingCategory
    let question: String?
    let spreadType: SpreadType?
    let drawnTarotCards: [DrawnTarotCard]
    let angelCard: AngelCard?
    let worryMood: WorryMood?
    let summaryText: String

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        category: ReadingCategory,
        question: String? = nil,
        spreadType: SpreadType? = nil,
        drawnTarotCards: [DrawnTarotCard] = [],
        angelCard: AngelCard? = nil,
        worryMood: WorryMood? = nil,
        summaryText: String
    ) {
        self.id = id
        self.date = date
        self.category = category
        self.question = question
        self.spreadType = spreadType
        self.drawnTarotCards = drawnTarotCards
        self.angelCard = angelCard
        self.worryMood = worryMood
        self.summaryText = summaryText
    }
}
