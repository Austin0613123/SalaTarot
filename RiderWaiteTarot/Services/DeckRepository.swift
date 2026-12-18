import Foundation

final class DeckRepository {
    static let shared = DeckRepository()

    let tarotCards: [TarotCard]
    let angelCards: [AngelCard]

    private init() {
        let major = Self.loadJSON(filename: "major_arcana", as: [TarotCard].self)
        let minor = Self.loadJSONIfPresent(filename: "minor_arcana", as: [TarotCard].self) ?? []
        self.tarotCards = major + minor
        self.angelCards = Self.loadJSON(filename: "angel_cards", as: [AngelCard].self)
    }

    /// 未來擴充 56 張小阿爾克那時，只需加入 minor_arcana.json 並於此合併載入即可
    var allTarotCards: [TarotCard] {
        tarotCards
    }

    func card(byId id: String) -> TarotCard? {
        tarotCards.first { $0.id == id }
    }

    func shuffledTarotDeck() -> [TarotCard] {
        tarotCards.shuffled()
    }

    func drawRandomTarotCard(position: SpreadPosition? = nil) -> DrawnTarotCard {
        let card = tarotCards.randomElement() ?? tarotCards[0]
        let isReversed = Bool.random()
        return DrawnTarotCard(
            card: card,
            isReversed: isReversed,
            positionTitle: position?.title,
            positionSubtitle: position?.subtitle
        )
    }

    func drawTarotCards(from indices: [Int], in deck: [TarotCard], spread: SpreadType) -> [DrawnTarotCard] {
        let positions = spread.positions
        return indices.enumerated().compactMap { offset, deckIndex in
            guard deck.indices.contains(deckIndex) else { return nil }
            let pos = positions.indices.contains(offset) ? positions[offset] : nil
            return DrawnTarotCard(
                card: deck[deckIndex],
                isReversed: Bool.random(),
                positionTitle: pos?.title,
                positionSubtitle: pos?.subtitle
            )
        }
    }

    func drawAngelCard(for mood: WorryMood) -> AngelCard {
        guard !angelCards.isEmpty else {
            fatalError("angel_cards.json 載入失敗")
        }
        // 75% 機率優先從對應今日苦惱心境的主題中抽出最貼合的祝福，25% 保留宇宙隨機驚喜
        let preferred = angelCards.filter { mood.preferredThemes.contains($0.theme) }
        if !preferred.isEmpty && Int.random(in: 1...100) <= 75 {
            return preferred.randomElement() ?? angelCards[0]
        }
        return angelCards.randomElement() ?? angelCards[0]
    }

    private static func loadJSON<T: Decodable>(filename: String, as type: T.Type) -> T {
        guard let url = Bundle.main.url(forResource: filename, withExtension: "json") else {
            fatalError("找不到內建資料檔：\(filename).json")
        }
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            fatalError("解析 \(filename).json 失敗：\(error)")
        }
    }

    private static func loadJSONIfPresent<T: Decodable>(filename: String, as type: T.Type) -> T? {
        guard let url = Bundle.main.url(forResource: filename, withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
