import Foundation
import SwiftUI

final class ReadingStorage: ObservableObject {
    static let shared = ReadingStorage()

    @Published private(set) var records: [ReadingRecord] = []
    @Published private(set) var todayDailyRecord: ReadingRecord?
    @Published private(set) var unlockedTarotCardIDs: Set<String> = []

    private var activeNamespace: String = "default"

    private var recordsKey: String { "rider_waite_tarot_records_\(activeNamespace)" }
    private var dailyDateKey: String { "rider_waite_daily_date_\(activeNamespace)" }
    private var dailyRecordKey: String { "rider_waite_daily_record_\(activeNamespace)" }
    private var unlockedCardsKey: String { "rider_waite_unlocked_cards_\(activeNamespace)" }

    private init() {
        loadAll()
    }

    /// 切換登入帳號時自動隔離各帳號在本機保存的抽牌與日曆紀錄
    func switchUser(username: String) {
        let clean = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let nextNamespace = clean.isEmpty ? "default" : clean
        guard nextNamespace != activeNamespace else { return }
        activeNamespace = nextNamespace
        loadAll()
    }

    var todayDateString: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    var formattedTodayDisplay: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        formatter.dateFormat = "yyyy年M月d日 EEEE"
        return formatter.string(from: Date())
    }

    func saveTodayDailyFortune(_ drawn: DrawnTarotCard) -> ReadingRecord {
        let record = ReadingRecord(
            date: Date(),
            category: .dailyFortune,
            drawnTarotCards: [drawn],
            summaryText: drawn.activeMeaning.dailyFortune
        )
        todayDailyRecord = record
        UserDefaults.standard.set(todayDateString, forKey: dailyDateKey)
        if let encoded = try? JSONEncoder().encode(record) {
            UserDefaults.standard.set(encoded, forKey: dailyRecordKey)
        }
        appendRecord(record)
        unlockTarotCards([drawn.card.id])
        return record
    }

    func saveQuestionReading(
        question: String,
        spread: SpreadType,
        drawnCards: [DrawnTarotCard],
        summaryText: String
    ) {
        let record = ReadingRecord(
            date: Date(),
            category: .questionReading,
            question: question,
            spreadType: spread,
            drawnTarotCards: drawnCards,
            summaryText: summaryText
        )
        appendRecord(record)
        unlockTarotCards(drawnCards.map(\.card.id))
    }

    func unlockTarotCards(_ ids: [String]) {
        var changed = false
        for id in ids where !id.isEmpty {
            if unlockedTarotCardIDs.insert(id).inserted {
                changed = true
            }
        }
        if changed {
            UserDefaults.standard.set(Array(unlockedTarotCardIDs), forKey: unlockedCardsKey)
        }
    }

    /// 連續抽牌天數（Streak）：從今天（若今日未抽則從昨天）往回連續有每日運勢的天數
    var currentStreakDays: Int {
        let keys = dailyFortuneDateKeys()
        let cal = Calendar.current
        var cursor = cal.startOfDay(for: Date())
        if !keys.contains(DailyScoreEngine.dateString(for: cursor)) {
            guard let yesterday = cal.date(byAdding: .day, value: -1, to: cursor),
                  keys.contains(DailyScoreEngine.dateString(for: yesterday)) else {
                return 0
            }
            cursor = yesterday
        }
        var streak = 0
        while keys.contains(DailyScoreEngine.dateString(for: cursor)) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return streak
    }

    func saveAngelGuidance(mood: WorryMood, card: AngelCard) {
        let record = ReadingRecord(
            date: Date(),
            category: .angelGuidance,
            angelCard: card,
            worryMood: mood,
            summaryText: card.affirmation
        )
        appendRecord(record)
    }

    func deleteRecords(at offsets: IndexSet) {
        records.remove(atOffsets: offsets)
        persistRecords()
    }

    func dailyFortuneRecord(on date: Date) -> ReadingRecord? {
        let targetKey = DailyScoreEngine.dateString(for: date)
        if let today = todayDailyRecord,
           DailyScoreEngine.dateString(for: today.date) == targetKey {
            return today
        }
        return records.first {
            $0.category == .dailyFortune && DailyScoreEngine.dateString(for: $0.date) == targetKey
        }
    }

    func dailyFortuneDateKeys() -> Set<String> {
        var keys = Set<String>()
        if let today = todayDailyRecord {
            keys.insert(DailyScoreEngine.dateString(for: today.date))
        }
        for record in records where record.category == .dailyFortune {
            keys.insert(DailyScoreEngine.dateString(for: record.date))
        }
        return keys
    }

    func clearAllRecords() {
        records.removeAll()
        persistRecords()
    }

    private func appendRecord(_ record: ReadingRecord) {
        records.insert(record, at: 0)
        if records.count > 100 {
            records = Array(records.prefix(100))
        }
        persistRecords()
    }

    private func loadAll() {
        if let data = UserDefaults.standard.data(forKey: recordsKey),
           let decoded = try? JSONDecoder().decode([ReadingRecord].self, from: data) {
            self.records = decoded
        } else {
            self.records = []
        }

        if let savedDate = UserDefaults.standard.string(forKey: dailyDateKey),
           savedDate == todayDateString,
           let dailyData = UserDefaults.standard.data(forKey: dailyRecordKey),
           let dailyDecoded = try? JSONDecoder().decode(ReadingRecord.self, from: dailyData) {
            self.todayDailyRecord = dailyDecoded
        } else {
            self.todayDailyRecord = nil
        }

        var unlocked = Set(UserDefaults.standard.stringArray(forKey: unlockedCardsKey) ?? [])
        for r in records {
            for drawn in r.drawnTarotCards {
                unlocked.insert(drawn.card.id)
            }
        }
        if let today = todayDailyRecord {
            for drawn in today.drawnTarotCards {
                unlocked.insert(drawn.card.id)
            }
        }
        self.unlockedTarotCardIDs = unlocked
    }

    private func persistRecords() {
        if let encoded = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(encoded, forKey: recordsKey)
        }
    }
}
