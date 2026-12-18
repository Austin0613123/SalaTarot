import Foundation

struct WeeklySummary: Identifiable, Codable, Equatable {
    let id: String              // 例如 "2026-W49"
    let weekRangeTitle: String  // 例如 "12/07 – 12/13"
    let headline: String
    let worryObservation: String
    let outcomePromise: String
    let closingNote: String
    let templateIndex: Int
    let recordCount: Int
    let averageScore: Int
    let generatedAt: Date
}

/// 每週心語小總結引擎：整合本週抽牌、問題占卜與天使卡心境，並透過持久化模板追蹤確保每週文案不重複
final class WeeklySummaryEngine {
    static let shared = WeeklySummaryEngine()

    private let cacheKey = "sala_weekly_summaries_v1"
    private let usedTemplatesKey = "sala_used_weekly_templates_v1"

    private init() {}

    // 12 組截然不同的「終會有結果」意象與結尾承諾，透過 usedTemplates 嚴格輪換避免重複
    private let outcomeTemplates: [(headline: String, promise: String, closing: String)] = [
        (
            "晨霧終會散去，路其實一直在腳下",
            "這段時間在心裡反覆打轉的念頭，看似還沒出現標準答案，但其實每一次猶豫都在幫你篩選出真正適合自己的選擇。霧氣散開時，你會看見那個讓你鬆一口氣的結果正安靜等著你。",
            "不用急著在一夕之間想通所有事，你走過的每一步都算數喔。"
        ),
        (
            "埋在土裡的種子，早已悄悄發芽",
            "你可能覺得努力了好一陣子卻還沒看見明顯回音，但生命裡很多好結果都是在看不見的地底下先紮根的。再多給自己一點點耐心，屬於你的收成正沿著季節向你走來。",
            "請相信時間的溫柔安排，好消息正在路上了。"
        ),
        (
            "潮汐總有回溫的時候",
            "情緒與局勢的起伏並不是在為難你，而是在把不適合的雜質慢慢沖走。等這一陣浪潮平靜下來，留在沙灘上的，會是更清晰、也更值得你珍惜的答案。",
            "累的時候就靠岸喘口氣，薩拉陪你一起等天晴。"
        ),
        (
            "散落的拼圖，正一塊塊歸位",
            "這週那些讓你覺得有點混亂或拉扯的片段，單獨看或許讓人煩心，但拉遠一點看，它們其實都在幫你拼出下一階段更完整的藍圖。很快你就會恍然大悟，原來一切都有意義。",
            "放心把還沒對齊的那一角交給時間，它會溫柔幫你補齊。"
        ),
        (
            "慢火細熬的日子，會萃出最踏實的甜",
            "現在卡住的地方不是死胡同，而是在提醒你調整火候與節奏。那些看似繞了一點遠路的過程，最後都會轉化成讓你心安的結果，讓你回頭看時慶幸自己沒有放棄。",
            "好好吃飯、好好睡覺，剩下的交給慢慢發酵的好運吧。"
        ),
        (
            "雲層再厚，星光依然在為你定位",
            "偶爾看不清前方的時候，很容易懷疑自己是不是選錯了方向。但其實只要你還願意誠實面對感受，就沒有真正偏離軌道——烏雲過後，清晰的結果自然會照亮你的決定。",
            "今晚也請溫柔肯定認真生活的自己喔。"
        ),
        (
            "每一朵花，都有只屬於自己的花期",
            "別因為身邊的節奏很快，就逼自己立刻交出完美的答卷。你此刻掛心的這件事正在屬於它的時區裡慢慢成熟，等到對的時機一到，結果會比你硬撐催促來得更加圓滿。",
            "你沒有落後，你只是在準備綻放得更穩、更久。"
        ),
        (
            "風向正在悄悄轉為順風",
            "這陣子承受的壓力與內耗，其實已經悄悄走到尾聲。接下來事情會從「費力推著走」慢慢變成「順著氣流往前」，原本懸在心頭的石頭也將迎來塵埃落定的那一刻。",
            "深吸一口氣，把肩膀放輕鬆，好轉正在發生中。"
        ),
        (
            "遠行的船，終究會看見燈塔",
            "你在心底反覆權衡的煩惱，代表你非常認真看待自己的人生。這份用心不會白費，當關鍵的線索在接下來浮現時，你會很篤定地迎來那個讓你點頭微笑的結果。",
            "帶著溫柔與勇氣往前，你的方向感比想像中更準確。"
        ),
        (
            "留白之後，答案會自己浮出水面",
            "有些難題越是緊盯越容易打結，反而當你稍微鬆開握緊的拳頭、把生活過回舒服的節奏，轉機與結果就會出其不意地主動敲門。別怕短暫的停頓，那正是好運入場的空隙。",
            "今天先別跟煩惱硬碰硬，留一點空白給驚喜吧。"
        ),
        (
            "經歷過微涼的黎明，日出會格外溫暖",
            "最近讓你隱隱不安的小課題，其實正帶你跨過一個重要的成長門檻。跨越之後你會發現，原本擔心到睡不著的事，終究會化作一段雲淡風輕的好結果。",
            "你比自己以為的更有韌性，天亮就在不遠處了。"
        ),
        (
            "所有真誠的期待，都會以另一種方式回應你",
            "無論你這週掛心的是關係、未來還是內心的平衡，宇宙都有聽見你的聲音。結果或許會比預期多一點驚喜與轉折，但最終都會把你帶往更安心、更自在的位置。",
            "把心放輕，溫柔迎接即將抵達的好消息。"
        )
    ]

    func weekIdentifier(for date: Date) -> String {
        let cal = Calendar(identifier: .iso8601)
        let year = cal.component(.yearForWeekOfYear, from: date)
        let week = cal.component(.weekOfYear, from: date)
        return String(format: "%04d-W%02d", year, week)
    }

    func weekDateInterval(for date: Date) -> DateInterval {
        var cal = Calendar.current
        cal.firstWeekday = 2 // 週一為一週起點
        if let interval = cal.dateInterval(of: .weekOfYear, for: date) {
            return interval
        }
        return DateInterval(start: date, duration: 7 * 86400)
    }

    func weekRangeString(for date: Date) -> String {
        let interval = weekDateInterval(for: date)
        let endDisplay = Calendar.current.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hant_TW")
        df.dateFormat = "M/d"
        return "\(df.string(from: interval.start)) – \(df.string(from: endDisplay))"
    }

    func summary(for weekDate: Date, userName: String, birthDate: Date? = nil, allRecords: [ReadingRecord]) -> WeeklySummary {
        let weekID = weekIdentifier(for: weekDate)
        let interval = weekDateInterval(for: weekDate)
        let weekRecords = allRecords.filter { $0.date >= interval.start && $0.date < interval.end }

        // 計算本週平均個人運勢值（與首頁／月曆一致，納入出生日期）
        let avgScore = averageWeeklyScore(userName: userName, birthDate: birthDate, interval: interval, weekRecords: weekRecords)
        let worryObservation = buildWorryObservation(userName: userName, weekRecords: weekRecords)

        var cached = loadCachedSummaries()
        if let existing = cached[weekID] {
            // 保留已鎖定的不重複模板，同時當本週有新抽牌紀錄時更新煩惱觀察與統計數字
            let refreshed = WeeklySummary(
                id: existing.id,
                weekRangeTitle: weekRangeString(for: weekDate),
                headline: existing.headline,
                worryObservation: worryObservation,
                outcomePromise: existing.outcomePromise,
                closingNote: existing.closingNote,
                templateIndex: existing.templateIndex,
                recordCount: weekRecords.count,
                averageScore: avgScore,
                generatedAt: existing.generatedAt
            )
            cached[weekID] = refreshed
            saveCachedSummaries(cached)
            return refreshed
        }

        // 挑選尚未使用過的模板（若全部 12 組都用過一輪，則重置但仍避開上一週剛用過的編號）
        var used = loadUsedTemplateIndices()
        let lastUsed = used.last
        let allIndices = Array(0..<outcomeTemplates.count)
        var available = allIndices.filter { !used.contains($0) }
        if available.isEmpty {
            used.removeAll()
            available = allIndices.filter { $0 != lastUsed }
        }

        let seed = DailyScoreEngine.stableHash("\(userName)|\(weekID)|WeeklySala")
        let pickedIndex = available[Int(seed % UInt64(available.count))]
        used.append(pickedIndex)
        saveUsedTemplateIndices(used)

        let tpl = outcomeTemplates[pickedIndex]
        let created = WeeklySummary(
            id: weekID,
            weekRangeTitle: weekRangeString(for: weekDate),
            headline: tpl.headline,
            worryObservation: worryObservation,
            outcomePromise: tpl.promise,
            closingNote: tpl.closing,
            templateIndex: pickedIndex,
            recordCount: weekRecords.count,
            averageScore: avgScore,
            generatedAt: Date()
        )
        cached[weekID] = created
        saveCachedSummaries(cached)
        return created
    }

    private func buildWorryObservation(userName: String, weekRecords: [ReadingRecord]) -> String {
        let namePrefix = userName.isEmpty ? "親愛的你" : userName

        // 1. 優先檢視本週問過的問題與選過的天使卡心境
        let questions = weekRecords.compactMap { $0.question?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let moods = weekRecords.compactMap { $0.worryMood }.filter { $0 != .open }
        let dailyCards = weekRecords.filter { $0.category == .dailyFortune }.compactMap { $0.drawnTarotCards.first }

        if let firstQuestion = questions.first {
            let topic = TarotReadingEngine.shared.detectTopic(from: firstQuestion)
            let extraMood = moods.first.map { "，同時心裡也帶著一點「\($0.rawValue)」的情緒" } ?? ""
            return "\(namePrefix)，看得出來你這一週最掛心的是「\(topic.rawValue)」相關的課題（特別是「\(firstQuestion)」）\(extraMood)。"
        }

        if let topMood = mostFrequent(moods) {
            let cardNote = dailyCards.first.map { "，搭配本週出現的「\($0.card.nameZH)（\($0.orientationLabel)）」能量" } ?? ""
            return "\(namePrefix)，這週你心裡隱約在意著「\(topMood.rawValue)」帶來的拉扯\(cardNote)，也許一時還說不清下一步該怎麼走。"
        }

        if !dailyCards.isEmpty {
            let reversedCount = dailyCards.filter { $0.isReversed }.count
            let sampleCard = dailyCards[0]
            if reversedCount > dailyCards.count / 2 {
                return "\(namePrefix)，這一週你抽到了較多逆位牌（如「\(sampleCard.card.nameZH)・逆位」），感覺你心裡正默默消化一些還沒說出口的壓力與小糾結。"
            } else {
                let kw = sampleCard.activeMeaning.keywords.first ?? "新方向"
                return "\(namePrefix)，從本週的「\(sampleCard.card.nameZH)（\(sampleCard.orientationLabel)）」等牌面來看，你正站在「\(kw)」的轉折點上，一邊期待突破、一邊又難免有點小忐忑。"
            }
        }

        return "\(namePrefix)，這一週也許生活忙碌得沒來得及天天抽牌，但心裡那份默默掛記著、想找個踏實方向的小煩惱，其實一直都在等你好好傾聽。"
    }

    private func averageWeeklyScore(userName: String, birthDate: Date?, interval: DateInterval, weekRecords: [ReadingRecord]) -> Int {
        var total = 0
        var count = 0
        let cal = Calendar.current
        for offset in 0..<7 {
            if let day = cal.date(byAdding: .day, value: offset, to: interval.start) {
                let dayKey = DailyScoreEngine.dateString(for: day)
                let matchingDaily = weekRecords.first {
                    $0.category == .dailyFortune && DailyScoreEngine.dateString(from: $0.date) == dayKey
                }?.drawnTarotCards.first
                total += DailyScoreEngine.compute(for: userName, on: day, drawnCard: matchingDaily, birthDate: birthDate).score
                count += 1
            }
        }
        return count > 0 ? total / count : 80
    }

    private func mostFrequent<T: Hashable>(_ items: [T]) -> T? {
        var counts: [T: Int] = [:]
        for item in items { counts[item, default: 0] += 1 }
        return counts.max(by: { $0.value < $1.value })?.key
    }

    private func loadCachedSummaries() -> [String: WeeklySummary] {
        guard let data = UserDefaults.standard.data(forKey: cacheKey),
              let decoded = try? JSONDecoder().decode([String: WeeklySummary].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func saveCachedSummaries(_ map: [String: WeeklySummary]) {
        if let encoded = try? JSONEncoder().encode(map) {
            UserDefaults.standard.set(encoded, forKey: cacheKey)
        }
    }

    private func loadUsedTemplateIndices() -> [Int] {
        UserDefaults.standard.array(forKey: usedTemplatesKey) as? [Int] ?? []
    }

    private func saveUsedTemplateIndices(_ indices: [Int]) {
        UserDefaults.standard.set(indices, forKey: usedTemplatesKey)
    }
}

private extension DailyScoreEngine {
    static func dateString(from date: Date) -> String {
        dateString(for: date)
    }
}
