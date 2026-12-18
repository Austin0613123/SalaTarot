import Foundation

enum ZodiacElement: String, Codable {
    case fire = "火象"
    case earth = "土象"
    case air = "風象"
    case water = "水象"
}

enum ZodiacSign: Int, CaseIterable, Codable, Identifiable {
    case aries = 0
    case taurus
    case gemini
    case cancer
    case leo
    case virgo
    case libra
    case scorpio
    case sagittarius
    case capricorn
    case aquarius
    case pisces

    var id: Int { rawValue }

    var nameZH: String {
        switch self {
        case .aries: return "牡羊座"
        case .taurus: return "金牛座"
        case .gemini: return "雙子座"
        case .cancer: return "巨蟹座"
        case .leo: return "獅子座"
        case .virgo: return "處女座"
        case .libra: return "天秤座"
        case .scorpio: return "天蠍座"
        case .sagittarius: return "射手座"
        case .capricorn: return "摩羯座"
        case .aquarius: return "水瓶座"
        case .pisces: return "雙魚座"
        }
    }

    var shortName: String {
        String(nameZH.prefix(2))
    }

    var symbol: String {
        switch self {
        case .aries: return "♈\u{FE0E}"
        case .taurus: return "♉\u{FE0E}"
        case .gemini: return "♊\u{FE0E}"
        case .cancer: return "♋\u{FE0E}"
        case .leo: return "♌\u{FE0E}"
        case .virgo: return "♍\u{FE0E}"
        case .libra: return "♎\u{FE0E}"
        case .scorpio: return "♏\u{FE0E}"
        case .sagittarius: return "♐\u{FE0E}"
        case .capricorn: return "♑\u{FE0E}"
        case .aquarius: return "♒\u{FE0E}"
        case .pisces: return "♓\u{FE0E}"
        }
    }

    var element: ZodiacElement {
        switch self {
        case .aries, .leo, .sagittarius: return .fire
        case .taurus, .virgo, .capricorn: return .earth
        case .gemini, .libra, .aquarius: return .air
        case .cancer, .scorpio, .pisces: return .water
        }
    }

    var sunTrait: String {
        switch self {
        case .aries: return "直率勇敢、行動力十足，總是帶著赤子之心迎向挑戰。"
        case .taurus: return "沉穩踏實、懂得品味生活美好，對重視的人事物極為長情。"
        case .gemini: return "靈活好奇、思緒敏銳，總能在日常裡發現新鮮靈感與話題。"
        case .cancer: return "溫柔細膩、共情力強，重視歸屬感與內心的安全港灣。"
        case .leo: return "溫暖耀眼、大方真誠，天生擁有照亮身邊人的感染力。"
        case .virgo: return "細心周到、追求質感與秩序，總用實際行動默默照顧他人。"
        case .libra: return "優雅溫和、重視和諧與美感，擅長在不同立場間找到平衡。"
        case .scorpio: return "深情專注、洞察力極強，對真實與靈魂連結有深刻渴望。"
        case .sagittarius: return "自由樂觀、熱愛探索遠方，總是相信前方有更寬廣的風景。"
        case .capricorn: return "堅毅自律、目標清晰，會一步一腳印把理想變成現實。"
        case .aquarius: return "獨立清醒、想法前衛，忠於內心節奏並珍惜精神共鳴。"
        case .pisces: return "浪漫柔和、直覺天賦極高，總能溫柔感知世界細微的情緒。"
        }
    }

    var moonTrait: String {
        switch self {
        case .aries: return "情緒來去直接真誠，需要即時抒發與獨自衝刺的空間來充電。"
        case .taurus: return "在安穩步調、美食與熟悉環境中，最能找回內在的踏實安寧。"
        case .gemini: return "傾訴、閱讀與記錄想法，是你消化不安與整理心情的最好方式。"
        case .cancer: return "內心柔軟重情，被理解與被溫柔接住，就是你最大的安全感來源。"
        case .leo: return "渴望真心肯定與溫暖互動，被珍惜時會綻放滿滿的溫柔能量。"
        case .virgo: return "透過把生活理出秩序與解決小問題，內心就能慢慢安定下來。"
        case .libra: return "在和諧氣氛與雙向理解的關係裡，心情會感到特別舒展平和。"
        case .scorpio: return "情感深沉而保護色較重，只在全然信任的人面前展現最柔軟的心。"
        case .sagittarius: return "需要心理自由與未來盼望，換個環境透透氣就能瞬間釋放壓力。"
        case .capricorn: return "習慣先扛起責任再消化情緒，記得偶爾允許自己依賴與休息。"
        case .aquarius: return "傾向先抽離冷靜觀察感受，保有獨立思緒空間會讓你格外安心。"
        case .pisces: return "容易共感周遭氣場，獨處冥想、音樂與睡眠是你最棒的療癒儀式。"
        }
    }

    var risingTrait: String {
        switch self {
        case .aries: return "給人俐落果斷、充滿朝氣的第一印象，遇事總能迅速展開行動。"
        case .taurus: return "散發從容溫潤、令人安心的氣場，節奏穩健且很有生活美感。"
        case .gemini: return "看起來親切機靈、好相處，眼神帶著好奇與輕盈的溝通魅力。"
        case .cancer: return "自帶柔和親切的守護氣息，讓人不知不覺就想向你傾訴心事。"
        case .leo: return "舉止大方有存在感，即使安靜坐著也散發自信與溫暖光采。"
        case .virgo: return "給人清爽整潔、細心專業的印象，細節總能被你優雅照顧到。"
        case .libra: return "外在優雅得體、笑起來特別有親和力，天生帶著協調氣氛的魅力。"
        case .scorpio: return "氣質深邃帶點神祕吸引力，沉靜觀察的眼神讓人印象深刻。"
        case .sagittarius: return "散發開朗真誠與不拘小節的氣息，彷彿隨時準備迎接好風景。"
        case .capricorn: return "看起來成熟可靠、有擔當，隨著時間會越顯從容與高級質感。"
        case .aquarius: return "自帶獨特清新氣質與獨立品味，不隨波逐流反而格外迷人。"
        case .pisces: return "溫柔夢幻、眼神清澈沒有攻擊性，讓人感到如微風般治癒舒適。"
        }
    }

    var mercuryTrait: String {
        switch self {
        case .aries: return "思考直覺明快、說話直指核心。"
        case .taurus: return "思緒穩重務實、做決定前會反覆掂量。"
        case .gemini: return "聯想力豐富、舉一反三且表達生動。"
        case .cancer: return "溝通重視情緒溫度與記憶細節。"
        case .leo: return "表達生動有感染力、喜歡大方分享觀點。"
        case .virgo: return "邏輯清晰縝密、擅長抽絲剝繭找解法。"
        case .libra: return "說話圓融得體、習慣多角度衡量利弊。"
        case .scorpio: return "思考深入透徹、一眼能看穿弦外之音。"
        case .sagittarius: return "視野開闊宏觀、喜歡探索背後的意義。"
        case .capricorn: return "條理分明務實、重視可行性與長遠規劃。"
        case .aquarius: return "跳脫框架思考、常有令人驚豔的獨特見解。"
        case .pisces: return "思維富有畫面感與詩意、直覺感知敏銳。"
        }
    }

    var venusTrait: String {
        switch self {
        case .aries: return "愛得真誠熱烈，喜歡心動就勇敢靠近。"
        case .taurus: return "重視細水長流的陪伴、安心感與生活儀式。"
        case .gemini: return "最容易被聊得來、能一起探索世界的人吸引。"
        case .cancer: return "在愛裡極為溫柔體貼，重視互相照顧與歸屬。"
        case .leo: return "浪漫專一，喜歡光明正大地寵愛與被珍惜。"
        case .virgo: return "把愛藏在細節裡，用貼心行動表達在意。"
        case .libra: return "嚮往平等優雅、彼此欣賞的靈魂伴侶氛圍。"
        case .scorpio: return "渴望深層專一的靈魂共振，認定了就極為長情。"
        case .sagittarius: return "喜歡既能交心又能保有自由成長空間的關係。"
        case .capricorn: return "感情務實慎重，認定後願意一起走很長的路。"
        case .aquarius: return "欣賞獨立靈魂與精神契合，像朋友也是戀人。"
        case .pisces: return "溫柔浪漫且善解人意，相信愛裡細膩的心靈感應。"
        }
    }
}

struct ZodiacPlacement: Hashable {
    let sign: ZodiacSign
    let degreeInSign: Double

    var formattedDegree: String {
        let deg = Int(degreeInSign)
        let min = Int((degreeInSign - Double(deg)) * 60.0)
        return String(format: "%02d°%02d'", deg, min)
    }
}

struct NatalChart {
    let sun: ZodiacPlacement
    let moon: ZodiacPlacement
    let rising: ZodiacPlacement?      // 僅在有具體出生時間時計算
    let mercury: ZodiacPlacement
    let venus: ZodiacPlacement
    let isMoonNearBoundary: Bool      // 未填出生時間且月亮接近換座邊界時溫柔提示

    var dominantElement: ZodiacElement {
        var counts: [ZodiacElement: Int] = [:]
        let signs: [ZodiacSign] = [sun.sign, moon.sign, mercury.sign, venus.sign] + (rising.map { [$0.sign] } ?? [])
        for s in signs {
            counts[s.element, default: 0] += 1
        }
        return counts.max(by: { $0.value < $1.value })?.key ?? sun.sign.element
    }

    var personalSummary: String {
        if let rising {
            return "太陽\(sun.sign.nameZH)賦予你核心光芒，月亮\(moon.sign.nameZH)溫柔安放著內在情緒，而上升\(rising.sign.nameZH)則是世界最先看見的你。整體星盤以「\(dominantElement.rawValue)能量」為主軸。"
        } else {
            return "太陽\(sun.sign.nameZH)代表你的核心光芒，月亮\(moon.sign.nameZH)映照著內在情緒與安全感需求；整體以「\(dominantElement.rawValue)能量」為主軸。若補填出生時間，就能一併解鎖你的上升星座喔～"
        }
    }
}

/// 離線回歸黃道（Tropical Zodiac）天文星盤計算引擎
/// 採用標準 Meeus / J2000 軌道公式，精準計算太陽、月亮、上升（Ascendant）、水星與金星星座
enum AstrologyEngine {
    private static let deg2rad = Double.pi / 180.0
    private static let rad2deg = 180.0 / Double.pi

    static func calculateChart(for profile: LocalUserProfile) -> NatalChart {
        let c = profile.effectiveBirthComponents
        let localHour = Double(c.hour) + Double(c.minute) / 60.0
        let utcHour = localHour - profile.birthRegion.utcOffsetHours
        let jd = julianDay(year: c.year, month: c.month, day: c.day, utcHour: utcHour)

        let sunLon = sunEclipticLongitude(jd: jd)
        let moonLon = moonEclipticLongitude(jd: jd)
        let mercuryLon = innerPlanetGeocentricLongitude(jd: jd, planet: .mercury)
        let venusLon = innerPlanetGeocentricLongitude(jd: jd, planet: .venus)

        let sunPlacement = placement(fromLongitude: sunLon)
        let moonPlacement = placement(fromLongitude: moonLon)
        let mercuryPlacement = placement(fromLongitude: mercuryLon)
        let venusPlacement = placement(fromLongitude: venusLon)

        let risingPlacement: ZodiacPlacement?
        if profile.hasExactBirthTime {
            let ascLon = ascendantLongitude(
                jd: jd,
                latitudeDeg: profile.birthRegion.latitude,
                longitudeDeg: profile.birthRegion.longitude
            )
            risingPlacement = placement(fromLongitude: ascLon)
        } else {
            risingPlacement = nil
        }

        // 未填具體時間時，月亮一天移動約 13°，正午算出的度數若在 0°–7° 或 23°–30° 代表當日可能跨座
        let moonNearEdge = !profile.hasExactBirthTime && (moonPlacement.degreeInSign < 7.0 || moonPlacement.degreeInSign > 23.0)

        return NatalChart(
            sun: sunPlacement,
            moon: moonPlacement,
            rising: risingPlacement,
            mercury: mercuryPlacement,
            venus: venusPlacement,
            isMoonNearBoundary: moonNearEdge
        )
    }

    // MARK: - 儒略日（Julian Day）

    static func julianDay(year: Int, month: Int, day: Int, utcHour: Double) -> Double {
        var y = year
        var m = month
        if m <= 2 {
            y -= 1
            m += 12
        }
        let a = y / 100
        let b = 2 - a + (a / 4)
        let dayFrac = Double(day) + utcHour / 24.0
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + dayFrac + Double(b) - 1524.5
    }

    // MARK: - 太陽黃經（Meeus）

    static func sunEclipticLongitude(jd: Double) -> Double {
        let t = (jd - 2451545.0) / 36525.0
        let l0 = normalizeDegrees(280.46646 + 36000.76983 * t + 0.0003032 * t * t)
        let m = normalizeDegrees(357.52911 + 35999.05029 * t - 0.0001537 * t * t)
        let mRad = m * deg2rad
        let c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sin(mRad)
            + (0.019993 - 0.000101 * t) * sin(2 * mRad)
            + 0.000289 * sin(3 * mRad)
        let trueLon = l0 + c
        let omega = 125.04 - 1934.136 * t
        let apparentLon = trueLon - 0.00569 - 0.00478 * sin(omega * deg2rad)
        return normalizeDegrees(apparentLon)
    }

    // MARK: - 月亮黃經（Meeus 主要週期項，精度 ~0.2°）

    static func moonEclipticLongitude(jd: Double) -> Double {
        let t = (jd - 2451545.0) / 36525.0
        let lPrime = normalizeDegrees(218.3164477 + 481267.88123421 * t - 0.0015786 * t * t)
        let d = normalizeDegrees(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t) * deg2rad
        let m = normalizeDegrees(357.5291092 + 35999.0502909 * t - 0.0001536 * t * t) * deg2rad
        let mPrime = normalizeDegrees(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t) * deg2rad
        let f = normalizeDegrees(93.2720950 + 483202.0175233 * t - 0.0036539 * t * t) * deg2rad

        var lon = lPrime
        lon += 6.288774 * sin(mPrime)
        lon += 1.274027 * sin(2 * d - mPrime)
        lon += 0.658314 * sin(2 * d)
        lon += 0.213618 * sin(2 * mPrime)
        lon -= 0.185116 * sin(m)
        lon -= 0.114332 * sin(2 * f)
        lon += 0.058793 * sin(2 * d - 2 * mPrime)
        lon += 0.057066 * sin(2 * d - m - mPrime)
        lon += 0.053322 * sin(2 * d + mPrime)
        lon += 0.045758 * sin(2 * d - m)
        lon -= 0.040923 * sin(m - mPrime)
        lon -= 0.034720 * sin(d)
        lon -= 0.030383 * sin(m + mPrime)
        lon += 0.015327 * sin(2 * d - 2 * f)
        lon -= 0.012528 * sin(mPrime + 2 * f)
        lon += 0.010980 * sin(mPrime - 2 * f)
        lon += 0.010675 * sin(4 * d - mPrime)
        lon += 0.010034 * sin(3 * mPrime)

        return normalizeDegrees(lon)
    }

    // MARK: - 上升點黃經（Ascendant）

    static func ascendantLongitude(jd: Double, latitudeDeg: Double, longitudeDeg: Double) -> Double {
        let t = (jd - 2451545.0) / 36525.0
        // 格林威治平恆星時（度）
        let gmst = normalizeDegrees(280.46061837 + 360.98564736629 * (jd - 2451545.0) + 0.000387933 * t * t)
        // 當地恆星時（度）
        let lst = normalizeDegrees(gmst + longitudeDeg) * deg2rad
        // 黃赤交角
        let eps = (23.439291 - 0.0130042 * t) * deg2rad
        let lat = latitudeDeg * deg2rad

        // 標準占星上升點公式：東方地平線與黃道之交點
        let y = cos(lst)
        let x = -(sin(lst) * cos(eps) + tan(lat) * sin(eps))
        let asc = atan2(y, x) * rad2deg
        return normalizeDegrees(asc)
    }

    // MARK: - 水星與金星地心黃經（J2000 軌道根數）

    private enum InnerPlanet {
        case mercury
        case venus
    }

    private static func innerPlanetGeocentricLongitude(jd: Double, planet: InnerPlanet) -> Double {
        let d = jd - 2451545.0
        let earthPos = heliocentricXY(d: d, n: 0.0, i: 0.0, w: 102.9404 + 4.70935e-5 * d, a: 1.0, e: 0.016709 - 1.151e-9 * d, m0: 356.0470, mRate: 0.9856002585)

        let pPos: (x: Double, y: Double)
        switch planet {
        case .mercury:
            pPos = heliocentricXY(d: d, n: 48.3313 + 3.24587e-5 * d, i: 7.0047 + 5.00e-8 * d, w: 29.1241 + 1.01444e-5 * d, a: 0.387098, e: 0.205635 + 5.59e-10 * d, m0: 168.6562, mRate: 4.0923344368)
        case .venus:
            pPos = heliocentricXY(d: d, n: 76.6799 + 2.46590e-5 * d, i: 3.3946 + 2.75e-8 * d, w: 54.8910 + 1.38374e-5 * d, a: 0.723330, e: 0.006773 - 1.302e-9 * d, m0: 48.0052, mRate: 1.6021302244)
        }

        let gx = pPos.x - earthPos.x
        let gy = pPos.y - earthPos.y
        return normalizeDegrees(atan2(gy, gx) * rad2deg)
    }

    private static func heliocentricXY(
        d: Double, n: Double, i: Double, w: Double, a: Double, e: Double, m0: Double, mRate: Double
    ) -> (x: Double, y: Double) {
        let mRad = normalizeDegrees(m0 + mRate * d) * deg2rad
        // 解開普勒方程 E - e*sin(E) = M（牛頓迭代 5 次）
        var E = mRad + e * sin(mRad) * (1.0 + e * cos(mRad))
        for _ in 0..<5 {
            E = E - (E - e * sin(E) - mRad) / (1.0 - e * cos(E))
        }
        let xv = a * (cos(E) - e)
        let yv = a * sqrt(1.0 - e * e) * sin(E)
        let v = atan2(yv, xv)
        let r = sqrt(xv * xv + yv * yv)

        let nRad = n * deg2rad
        let iRad = i * deg2rad
        let vw = v + w * deg2rad

        let xh = r * (cos(nRad) * cos(vw) - sin(nRad) * sin(vw) * cos(iRad))
        let yh = r * (sin(nRad) * cos(vw) + cos(nRad) * sin(vw) * cos(iRad))
        return (xh, yh)
    }

    private static func placement(fromLongitude lon: Double) -> ZodiacPlacement {
        let norm = normalizeDegrees(lon)
        let index = Int(norm / 30.0) % 12
        let deg = norm - Double(index) * 30.0
        return ZodiacPlacement(sign: ZodiacSign(rawValue: index) ?? .aries, degreeInSign: deg)
    }

    private static func normalizeDegrees(_ deg: Double) -> Double {
        var r = deg.truncatingRemainder(dividingBy: 360.0)
        if r < 0 { r += 360.0 }
        return r
    }
}
