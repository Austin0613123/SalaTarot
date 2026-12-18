import Foundation

struct DailyPersonalFortune {
    let score: Int               // 60...99
    let levelTitle: String       // 例如「星光大吉」「溫潤順遂」
    let energyKeyword: String    // 今日專屬關鍵字
    let gentleWhisper: String    // 專屬今日小語
    let luckyElement: String     // 對應元素
    let lunarPhaseName: String   // 今日月相（新月、上弦月、滿月…）
    let lunarPhaseTip: String    // 月相簡短能量提醒
}

/// 依「使用者名字 × 生日 × 日期」於本機穩定計算每日整體運勢值，並結合真實天文月相提供每日能量播報
enum DailyScoreEngine {
    private static let energyKeywords = [
        "順勢開花", "溫柔轉機", "內心澄明", "貴人相助", "輕盈突破",
        "沉澱蓄力", "心想事成", "自在流動", "靈感閃現", "被愛包圍",
        "踏實收穫", "豁然開朗", "小確幸日", "溫和蛻變", "直覺精準",
        "好運靠岸", "鬆弛發光", "溫熱回應", "破霧前行", "豐盛回流",
        "安心落定", "奇遇敲門", "柔中帶剛", "星光同行"
    ]

    private static let elements = ["風之輕盈", "水之滋養", "火之勇氣", "土之踏實"]

    private static let whispersHigh = [
        "今天的你自帶柔和光環，放輕鬆做決定，宇宙會悄悄推你一把喔。",
        "好運正順著你的步調靠近，勇敢把心裡期待的事往前半步吧。",
        "今天特別適合相信直覺，容易在轉角遇見讓人會心一笑的小驚喜。",
        "整體氣場清澈明亮，把想說的話溫柔說出口，會得到溫暖回應。",
        "你的真誠今天特別有感染力，主動釋出善意會收回意想不到的好感。",
        "靈感與行動力同時在線，趁今天推進那件你一直想啟動的小計畫吧。",
        "今天像灑滿晨光的奶油吐司一樣香甜順口，放心收下身邊人的讚美。",
        "原本擔心的細節今天容易迎刃而解，事情會比你預想的更順利。",
        "非常適合約見想見的人、傳一則問候訊息，互動氛圍特別融洽。",
        "你的磁場今天與好消息同頻，記得多抬頭看看天空與身邊的小美好。",
        "今天在選擇面前不必過度反覆，第一個讓你心裡微亮的念頭就很準。",
        "人際與合作運悄悄升溫，大方展現你的想法會獲得欣賞與支持。",
        "這是一段非常適合許願與開新局的日子，把心打開迎接驚喜吧。",
        "今天做什麼都多了一分順手與餘裕，記得順道犒賞一下努力的自己。",
        "你的好心情就是最強的吸鐵，會把對的人和對的機會一起吸過來。",
        "過去累積的小善意與努力，今天很有機會在不經意間冒出可愛回音。",
        "今天的氛圍輕盈自在，很適合換個心情、穿喜歡的顏色出門走走。",
        "勇敢替自己爭取想要的條件吧，今天的運勢站在真誠又有底氣的你這邊。",
        "心裡那件掛念已久的小事，今天有機會聽見讓你鬆一口氣的新進展。",
        "把今天當成宇宙寄給你的小禮物，笑著拆開每一個平凡卻溫熱的瞬間。"
    ]

    private static let whispersMid = [
        "平穩就是今天最珍貴的禮物，不急著追趕，把眼前小事做好就很棒了。",
        "節奏雖然不快，但每一步都在幫你累積底氣，記得留點時間喘口氣喔。",
        "適合溫柔整理思緒的一天，放慢半拍反而更容易看清真正重要的事。",
        "保持一點彈性與微笑，小插曲很快就會化作意想不到的轉機。",
        "今天不必追求事事滿分，完成 80% 並保有好心情就已經非常優秀。",
        "把複雜的大事拆成三個可愛的小步驟，一件件打勾會特別有成就感。",
        "今天適合和懂你的人聊聊日常，一句輕鬆的玩笑就能沖淡所有緊繃。",
        "偶爾遇到別人節奏跟你不一樣別著急，守住自己的步伐最舒服。",
        "幫桌面或手機相簿清出一點小留白，思緒也會跟著清爽明亮起來。",
        "今天適合溫和觀察、少做衝動決定，讓資訊多飛一會兒答案更清楚。",
        "不疾不徐的日常最能滋養靈魂，中午記得好好吃頓讓自己開心的飯。",
        "心裡有疑問時先別急著逼出結論，帶著問題生活一天，靈感會自己來找你。",
        "今天的你特別適合傾聽與共鳴，你的溫柔回應會悄悄療癒身邊的人。",
        "把力氣花在可控的小事上，至於還沒定案的部分就先交給時間慢慢發酵。",
        "給自己安排一個 15 分鐘的小放空時段，能量充飽後效率會翻倍。",
        "今天的小確幸藏在細節裡：一杯剛好的熱飲、一首剛好切中情緒的歌。",
        "穩定推進的複利比一時衝刺更長久，你正在悄悄變得比昨天更篤定。",
        "對自己說一句「今天也辛苦了」，這份溫柔會讓整個晚上都柔和下來。",
        "若遇到需要溝通的事，用「我感覺…」開頭會比講道理更容易被聽見。",
        "今天就像微風吹拂的午後，安靜、踏實，也藏著慢慢成熟的好消息。"
    ]

    private static let whispersGentle = [
        "如果今天覺得有點累或心煩，別勉強自己完美，先好好照顧情緒最重要。",
        "能量稍微內收的一天，適合保護界線、早點休息，明天氣場就會回溫囉。",
        "暫時的卡關只是提醒你換個角度看世界，你已經比自己想得更堅強了。",
        "今天不需要急著給自己答案，泡杯熱飲、深呼吸，讓心慢慢安靜下來。",
        "別人無心的話不必全部往心裡搬，今天允許自己開啟「溫柔過濾模式」。",
        "覺得提不起勁不是退步，而是身體在提醒你該替自己多充一點電了。",
        "把今天當成情緒保養日，少滑一點讓你焦慮的動態，多陪陪自己。",
        "暫時沒有回音不代表被否定，只是對方或局勢也需要一點消化時間。",
        "今天適合對消耗你的事情禮貌說「先緩緩」，把溫柔留給最值得的自己。",
        "眼前的迷霧終究會散開，在看清之前，你唯一要做的就是別責怪自己。",
        "寫下三件今天讓你感到安心的小事，心裡的毛躁很快就會撫平。",
        "有些難題睡一覺就會變小一半，今晚請把煩惱放在床邊、早點蓋好被子。",
        "不必拿別人的進度表來催促自己，你正走在只屬於你的花期裡。",
        "若覺得心裡悶悶的，去洗個熱水澡或聞一點喜歡的香氣，能量就會重新流動。",
        "今天適合安靜做自己的事、少捲入無謂爭辯，平靜本身就是一種保護罩。",
        "給脆弱的情緒一張椅子坐下來，不必趕走它，被看見之後它就會慢慢變輕。",
        "今天不需要討好全世界，只要讓自己覺得舒服、不被委屈就滿分了。",
        "低谷往往是反彈前的蓄力，你正在默默整理掉不再適合自己的舊包袱。",
        "允許今天慢一點、鬆一點，薩拉在這裡陪你一起靜靜等風轉向。",
        "深吸四秒、吐氣六秒，把肩膀放下來——此刻的你已經做得很好了。"
    ]

    static func compute(
        for name: String,
        on date: Date = Date(),
        drawnCard: DrawnTarotCard? = nil,
        birthDate: Date? = nil
    ) -> DailyPersonalFortune {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let dateKey = dateString(for: date)
        let birthKey = birthDate.map { dateString(for: $0) } ?? ""
        let seed = stableHash("\(trimmed)|\(birthKey)|\(dateKey)|SalaTarot2026")

        // 基礎分數落在 64...96
        var score = 64 + Int(seed % 33)

        // 若當天已抽每日運勢牌，微微融合牌面能量（±4），讓整體感受更連貫
        if let drawn = drawnCard {
            let overall = drawn.activeMeaning.fortuneRatings.overall
            score += (overall - 3) * 2
            score = min(99, max(60, score))
        }

        let levelTitle: String
        let whisperPool: [String]
        switch score {
        case 88...99:
            levelTitle = "星光大吉"
            whisperPool = whispersHigh
        case 76...87:
            levelTitle = "溫潤順遂"
            whisperPool = whispersMid
        default:
            levelTitle = "靜心蓄能"
            whisperPool = whispersGentle
        }

        let keyword = energyKeywords[Int((seed / 7) % UInt64(energyKeywords.count))]
        let element = elements[Int((seed / 13) % UInt64(elements.count))]
        let whisper = whisperPool[Int((seed / 29) % UInt64(whisperPool.count))]
        let moon = lunarPhase(for: date)

        return DailyPersonalFortune(
            score: score,
            levelTitle: levelTitle,
            energyKeyword: keyword,
            gentleWhisper: whisper,
            luckyElement: element,
            lunarPhaseName: moon.name,
            lunarPhaseTip: moon.tip
        )
    }

    /// 依天文朔望月週期（29.53058867 天）計算當日真實月相與能量提醒
    static func lunarPhase(for date: Date) -> (name: String, tip: String) {
        // 基準新月：2000-01-06 18:14 UTC (Unix timestamp: 947182440)
        let synodicMonth = 29.53058867
        let daysSinceRef = (date.timeIntervalSince1970 - 947_182_440.0) / 86_400.0
        let age = ((daysSinceRef.truncatingRemainder(dividingBy: synodicMonth)) + synodicMonth)
            .truncatingRemainder(dividingBy: synodicMonth)

        switch age {
        case 0..<1.85, 27.68...30.0:
            return ("新月", "適合許下新願望與開啟溫柔起點")
        case 1.85..<5.54:
            return ("眉月", "適合播下意圖與蒐集新靈感")
        case 5.54..<9.23:
            return ("上弦月", "適合拿出行動力跨越小猶豫")
        case 9.23..<12.92:
            return ("盈凸月", "適合微調細節、迎接成果成熟")
        case 12.92..<16.61:
            return ("滿月", "能量飽滿高峰，適合感恩與釋放情緒")
        case 16.61..<20.30:
            return ("虧凸月", "適合分享收穫並整理內在感受")
        case 20.30..<23.99:
            return ("下弦月", "適合溫柔斷捨離、放下無謂內耗")
        default:
            return ("殘月", "適合靜心休養、替下個週期蓄能")
        }
    }

    static func dateString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "zh_Hant_TW")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// 跨重啟穩定的 FNV-1a 64-bit 雜湊（Swift 內建 Hasher 每次啟動會隨機加鹽，故不可用於日期固定分數）
    static func stableHash(_ text: String) -> UInt64 {
        var hash: UInt64 = 14695981039346656037
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return hash
    }
}
