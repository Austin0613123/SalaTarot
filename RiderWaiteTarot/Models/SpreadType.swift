import Foundation

struct SpreadPosition: Identifiable, Hashable, Codable {
    let id: Int
    let title: String
    let subtitle: String
}

enum SpreadType: String, CaseIterable, Identifiable, Codable {
    case single = "single"
    case pastPresentFuture = "past_present_future"
    case situationObstacleAdvice = "situation_obstacle_advice"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .single:
            return "單張直覺指引"
        case .pastPresentFuture:
            return "三張時間之流"
        case .situationObstacleAdvice:
            return "三張破局指引"
        }
    }

    var subtitle: String {
        switch self {
        case .single:
            return "抽 1 張牌・聚焦核心答案與當下能量"
        case .pastPresentFuture:
            return "抽 3 張牌・過去成因 → 現在狀態 → 未來走向"
        case .situationObstacleAdvice:
            return "抽 3 張牌・眼前現況 → 核心阻礙 → 行動建議"
        }
    }

    var cardCount: Int {
        switch self {
        case .single: return 1
        case .pastPresentFuture, .situationObstacleAdvice: return 3
        }
    }

    var positions: [SpreadPosition] {
        switch self {
        case .single:
            return [
                SpreadPosition(id: 0, title: "核心指引", subtitle: "針對此問題最直接的訊息與能量焦點")
            ]
        case .pastPresentFuture:
            return [
                SpreadPosition(id: 0, title: "過去成因", subtitle: "促成現況的背景脈絡與過往影響"),
                SpreadPosition(id: 1, title: "現在狀態", subtitle: "此刻正在發生的核心課題與能量"),
                SpreadPosition(id: 2, title: "未來走向", subtitle: "沿著目前趨勢最可能展開的結果")
            ]
        case .situationObstacleAdvice:
            return [
                SpreadPosition(id: 0, title: "眼前現況", subtitle: "你目前所處的位置與真實處境"),
                SpreadPosition(id: 1, title: "核心阻礙", subtitle: "需要正視的盲點、考驗或內在拉扯"),
                SpreadPosition(id: 2, title: "行動建議", subtitle: "牌靈給予你的破局關鍵與前進方向")
            ]
        }
    }
}
