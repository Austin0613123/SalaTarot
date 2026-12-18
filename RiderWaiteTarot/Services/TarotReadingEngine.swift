import Foundation

enum QuestionTopic: String {
    case love = "感情與關係"
    case career = "事業與學業"
    case wealth = "財富與資源"
    case general = "綜合人生指引"
}

struct PositionInterpretation: Identifiable {
    let id = UUID()
    let drawn: DrawnTarotCard
    let positionTitle: String
    let positionSubtitle: String
    let tailoredInsight: String
    let actionAdvice: String
}

struct ReadingSynthesis {
    let topic: QuestionTopic
    let headline: String
    let interpretations: [PositionInterpretation]
    let overallSummary: String
    let energyInsight: String
    let closingBlessing: String
}

final class TarotReadingEngine {
    static let shared = TarotReadingEngine()
    private init() {}

    func detectTopic(from question: String) -> QuestionTopic {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let loveKeywords = [
            "愛", "感情", "曖昧", "喜歡", "分手", "複合", "復合", "伴侶", "對象", "結婚", "婚姻",
            "桃花", "戀愛", "男友", "女友", "老公", "老婆", "暗戀", "他心裡", "她心裡",
            "已讀", "不回", "前任", "冷戰", "冷淡", "斷聯", "單身", "表白", "告白",
            "追求", "相親", "另一半", "聯絡", "在一起", "緣分", "他想", "她想", "關係"
        ]
        let careerKeywords = [
            "工作", "事業", "轉職", "離職", "升遷", "升職", "面試", "考試", "學業", "主管",
            "同事", "創業", "專案", "求職", "職場", "學校", "課業", "錄取", "跳槽", "職涯",
            "公司", "老闆", "實習", "留學", "研究所", "報告", "合作", "客戶", "offer"
        ]
        let wealthKeywords = [
            "錢", "財", "投資", "薪水", "加薪", "收入", "買房", "理財", "股票", "獎金",
            "生意", "合夥", "財務", "存款", "副業", "偏財", "賺錢", "基金", "開銷", "預算"
        ]

        if loveKeywords.contains(where: { trimmed.localizedCaseInsensitiveContains($0) }) {
            return .love
        }
        if careerKeywords.contains(where: { trimmed.localizedCaseInsensitiveContains($0) }) {
            return .career
        }
        if wealthKeywords.contains(where: { trimmed.localizedCaseInsensitiveContains($0) }) {
            return .wealth
        }
        return .general
    }

    func synthesize(
        question: String,
        spread: SpreadType,
        drawnCards: [DrawnTarotCard],
        natalChart: NatalChart? = nil
    ) -> ReadingSynthesis {
        let topic = detectTopic(from: question)
        let positions = spread.positions

        let interpretations: [PositionInterpretation] = drawnCards.enumerated().map { index, drawn in
            let posTitle = drawn.positionTitle ?? (positions.indices.contains(index) ? positions[index].title : "牌面指引")
            let posSub = drawn.positionSubtitle ?? (positions.indices.contains(index) ? positions[index].subtitle : "")
            let meaning = drawn.activeMeaning

            let topicDetail: String
            switch topic {
            case .love:
                topicDetail = meaning.love
            case .career:
                topicDetail = meaning.career
            case .wealth:
                topicDetail = meaning.wealth
            case .general:
                topicDetail = meaning.summary
            }

            let tailoredInsight = buildPositionNarrative(
                positionTitle: posTitle,
                drawn: drawn,
                topic: topic,
                topicDetail: topicDetail
            )

            return PositionInterpretation(
                drawn: drawn,
                positionTitle: posTitle,
                positionSubtitle: posSub,
                tailoredInsight: tailoredInsight,
                actionAdvice: meaning.advice
            )
        }

        let headline = buildHeadline(topic: topic, drawnCards: drawnCards)
        let overallSummary = buildOverallSummary(question: question, topic: topic, spread: spread, drawnCards: drawnCards)
        let energyInsight = buildEnergyAndAstroInsight(drawnCards: drawnCards, natalChart: natalChart)
        let closingBlessing = buildClosingBlessing(topic: topic, drawnCards: drawnCards)

        return ReadingSynthesis(
            topic: topic,
            headline: headline,
            interpretations: interpretations,
            overallSummary: overallSummary,
            energyInsight: energyInsight,
            closingBlessing: closingBlessing
        )
    }

    private func buildPositionNarrative(
        positionTitle: String,
        drawn: DrawnTarotCard,
        topic: QuestionTopic,
        topicDetail: String
    ) -> String {
        let cardName = "\(drawn.card.nameZH)（\(drawn.orientationLabel)）"
        let meaning = drawn.activeMeaning
        let kw = meaning.keywords.prefix(2).joined(separator: "、")

        if topic == .general {
            return "「\(positionTitle)」抽到\(cardName)，帶來「\(kw)」的訊號。\(meaning.summary)"
        } else {
            return "「\(positionTitle)」抽到\(cardName)，呼應著「\(kw)」的能量。回到你關心的\(topic.rawValue)：\(topicDetail)"
        }
    }

    private func buildHeadline(topic: QuestionTopic, drawnCards: [DrawnTarotCard]) -> String {
        guard let anchor = drawnCards.last else { return "星辰為你點亮方向" }
        let keyword = anchor.activeMeaning.keywords.first ?? "覺察前行"
        return "\(topic.rawValue)核心關鍵：\(keyword)"
    }

    private func buildOverallSummary(
        question: String,
        topic: QuestionTopic,
        spread: SpreadType,
        drawnCards: [DrawnTarotCard]
    ) -> String {
        let reversedCount = drawnCards.filter { $0.isReversed }.count
        let cleanQ = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let qPrefix = cleanQ.isEmpty ? "針對你心中的提問，" : "針對「\(cleanQ)」，"

        switch spread {
        case .single:
            guard let first = drawnCards.first else { return "" }
            let energyNote = first.isReversed
                ? "逆位牌面溫柔提醒你：此刻卡住的往往不是外在沒有路，而是內心某個還沒說出口的顧慮，先理順心境局勢就會跟著鬆動。"
                : "正位牌面呈現清晰而順暢的流動感，宇宙正支持你照著直覺跨出踏實的一步。"
            return "\(qPrefix)牌靈以「\(first.card.nameZH)（\(first.orientationLabel)）」直接給出回應。\(energyNote)"

        case .pastPresentFuture:
            guard drawnCards.count == 3 else { return "" }
            let past = drawnCards[0]
            let present = drawnCards[1]
            let future = drawnCards[2]
            let balanceLine = energyBalanceComment(reversedCount: reversedCount, total: 3)
            return "\(qPrefix)時間軸鋪展出一條清楚的軌跡：過去由「\(past.card.nameZH)（\(past.orientationLabel)）」埋下伏筆，塑造了此刻「\(present.card.nameZH)（\(present.orientationLabel)）」的心境與處境；順著這股能量走下去，未來會逐步邁向「\(future.card.nameZH)（\(future.orientationLabel)）」所預示的\(future.activeMeaning.keywords.first ?? "新階段")。\(balanceLine)"

        case .situationObstacleAdvice:
            guard drawnCards.count == 3 else { return "" }
            let sit = drawnCards[0]
            let obs = drawnCards[1]
            let adv = drawnCards[2]
            let balanceLine = energyBalanceComment(reversedCount: reversedCount, total: 3)
            return "\(qPrefix)眼前的實況映照在「\(sit.card.nameZH)（\(sit.orientationLabel)）」之中，真正讓你反覆拉扯的核心關卡來自「\(obs.card.nameZH)（\(obs.orientationLabel)）」點出的「\(obs.activeMeaning.keywords.first ?? "課題")」。破局的關鍵藏在「\(adv.card.nameZH)（\(adv.orientationLabel)）」所代表的「\(adv.activeMeaning.keywords.first ?? "轉念")」能量裡。\(balanceLine)"
        }
    }

    private func buildEnergyAndAstroInsight(drawnCards: [DrawnTarotCard], natalChart: NatalChart?) -> String {
        var parts: [String] = []

        // 1. 大阿爾克那比重分析
        let majorCount = drawnCards.filter { $0.card.arcana == .major }.count
        if drawnCards.count >= 3 && majorCount >= 2 {
            parts.append("這組牌出現了 \(majorCount) 張大阿爾克那，代表這件事對你來說不只是短暫插曲，而是具有轉折意義的重要階段課題。")
        } else if drawnCards.count == 1 && majorCount == 1 {
            parts.append("抽到大阿爾克那主牌，說明此刻的決定牽動著較深層的成長方向，值得多留一點靜心空間傾聽內在。")
        }

        // 2. 四元素能量結構
        var elementCounts: [String: Int] = [:]
        for drawn in drawnCards {
            let el = drawn.card.element
            if el.contains("火") { elementCounts["火", default: 0] += 1 }
            else if el.contains("水") { elementCounts["水", default: 0] += 1 }
            else if el.contains("風") { elementCounts["風", default: 0] += 1 }
            else if el.contains("土") { elementCounts["土", default: 0] += 1 }
        }
        if let dominant = elementCounts.max(by: { $0.value < $1.value }), dominant.value >= (drawnCards.count >= 3 ? 2 : 1) {
            switch dominant.key {
            case "火":
                parts.append("牌面以火元素（行動與熱情）為主調，答案往往在「主動嘗試」之後才會浮現，別讓過度等待冷卻了直覺。")
            case "水":
                parts.append("牌面流淌著濃郁的水元素（感受與連結），這件事的核心在於真實情緒與界線，誠實面對自己的感受比硬講道理更有效。")
            case "風":
                parts.append("牌面偏重風元素（思緒與溝通），釐清資訊、把模糊的猜測變成溫和直接的對話，能幫你省下八成內耗。")
            case "土":
                parts.append("牌面紮根於土元素（務實與累積），慢一點沒關係，把注意力放回看得見的日常步驟與實際資源，結果會最穩妥。")
            default:
                break
            }
        }

        // 3. 結合用戶個人本命星盤點評
        if let chart = natalChart {
            let sun = chart.sun.sign.nameZH
            let moon = chart.moon.sign.nameZH
            parts.append("結合你的本命盤（太陽\(sun)・月亮\(moon)），太陽\(sun)賦予你面對局勢的底氣，而月亮\(moon)提醒你在做選擇前先安頓好內在安全感——當你的心先穩下來，最對的時機就會靠過來。")
        }

        return parts.joined(separator: "\n")
    }

    private func buildClosingBlessing(topic: QuestionTopic, drawnCards: [DrawnTarotCard]) -> String {
        let reversedCount = drawnCards.filter { $0.isReversed }.count
        let seed = DailyScoreEngine.stableHash(drawnCards.map { $0.card.id + ($0.isReversed ? "R" : "U") }.joined(separator: "|"))

        let pool: [String]
        switch topic {
        case .love:
            pool = reversedCount > 0
                ? [
                    "在關係裡先溫柔抱住自己，真正懂你的人不需要你委屈縮小來換取靠近。",
                    "愛裡暫時的停頓不是句點，而是讓你看清彼此真實溫度的留白時刻。",
                    "別急著替還沒發生的結局下結論，把重心放回讓自己發光的生活裡，好緣分會自然對頻。"
                ]
                : [
                    "真誠永遠是關係裡最動人的魔法，放心去表達你心底那份溫暖吧。",
                    "當你願意帶著鬆弛感去愛，對方也能安心向你走近一步。",
                    "把期待交給時間慢慢發酵，屬於你的溫柔回應正在路上。"
                ]
        case .career:
            pool = reversedCount > 0
                ? [
                    "職涯偶爾需要微調航道，這不是退步，而是在替下一次起飛蓄滿底氣。",
                    "先照顧好自己的能量與專注度，穩紮穩打的每一步都會在未來替你說話。",
                    "不需要一次把整條路都想透，今天先完成眼前最重要的一小步就足夠棒了。"
                ]
                : [
                    "你的專業與努力正在被看見，帶著篤定與好奇心迎接接下來的新舞台吧。",
                    "順勢而為的同時保持自己的節奏，你比想像中更有掌握全局的實力。",
                    "機會偏愛準備好又願意舉手的人，安心把想法落成行動吧。"
                ]
        case .wealth:
            pool = [
                "豐盛來自清醒的選擇與踏實的累積，照顧好每一份資源，好運也會加倍回流。",
                "不盲從焦慮、按自己的步調穩健規劃，你的安全感與財務底氣正一步步變厚。",
                "把注意力放在真正能創造長期價值的事物上，豐足會以最安心的方式靠近你。"
            ]
        case .general:
            pool = reversedCount > 0
                ? [
                    "霧氣散去需要一點時間，但在那之前，請先溫柔地站到自己這一邊。",
                    "宇宙從不催促一朵花提早盛開，慢下來調整呼吸，答案會比想像更柔和地浮現。",
                    "每一次看似卡住的轉彎，都在溫柔地把你引向更適合你的風景。"
                ]
                : [
                    "你已經擁有走過這一程所需的智慧與勇氣，放心相信自己此刻的直覺吧。",
                    "願這組牌像一盞奶油色的小夜燈，陪你輕盈而篤定地邁向下一段光亮。",
                    "好運正與你的真誠同頻共振，深呼吸，溫柔迎接即將展開的新章節。"
                ]
        }

        return pool[Int(seed % UInt64(pool.count))]
    }

    private func energyBalanceComment(reversedCount: Int, total: Int) -> String {
        if reversedCount == 0 {
            return " 整體牌面全數正位，外在能量流動順暢，非常適合勇敢把握主動權。"
        } else if reversedCount == total {
            return " 整體牌面偏重逆位，代表此刻更需要慢下來處理內在調整與界線整理，先安頓好自己，外在局勢就會隨之轉順。"
        } else {
            return " 正逆位交織顯示局勢正處於動態平衡與轉化之中，善用優勢並溫柔修正盲點，就能走出最穩妥的道路。"
        }
    }
}
