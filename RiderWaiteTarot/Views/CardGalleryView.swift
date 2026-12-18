import SwiftUI

/// 78 張「我的牌靈圖鑑」收集進度頁：抽過的牌點亮並可點擊查看完整牌義，未抽過的牌呈柔和神秘剪影
struct CardGalleryView: View {
    enum SuitFilter: String, CaseIterable, Identifiable {
        case all = "全部 78 張"
        case major = "大阿爾克那"
        case wands = "權杖"
        case cups = "聖杯"
        case swords = "寶劍"
        case pentacles = "星幣"

        var id: String { rawValue }
    }

    @EnvironmentObject private var storage: ReadingStorage
    @State private var filter: SuitFilter = .all
    @State private var inspectedCard: DrawnTarotCard?

    private let allCards = DeckRepository.shared.tarotCards

    private var filteredCards: [TarotCard] {
        switch filter {
        case .all: return allCards
        case .major: return allCards.filter { $0.arcana == .major }
        case .wands: return allCards.filter { $0.suit == .wands }
        case .cups: return allCards.filter { $0.suit == .cups }
        case .swords: return allCards.filter { $0.suit == .swords }
        case .pentacles: return allCards.filter { $0.suit == .pentacles }
        }
    }

    private var unlockedCount: Int {
        allCards.filter { storage.unlockedTarotCardIDs.contains($0.id) }.count
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .tarot)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    progressHeader
                    filterBar

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(filteredCards) { card in
                            let isUnlocked = storage.unlockedTarotCardIDs.contains(card.id)
                            galleryCell(card: card, isUnlocked: isUnlocked)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }
        }
        .navigationTitle("我的牌靈圖鑑")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $inspectedCard) { drawn in
            TarotCardZoomSheet(drawn: drawn)
        }
    }

    private var progressHeader: some View {
        SalaWindowCard(title: "78 張韋特牌收集進度", accentColor: AppTheme.bronzeGold) {
            VStack(spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(unlockedCount)")
                        .font(.system(size: 32, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                    Text("/ \(allCards.count) 張已相遇")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                    if storage.currentStreakDays > 0 {
                        Text("連續抽牌 \(storage.currentStreakDays) 天")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.sageAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppTheme.sageTint))
                    }
                }

                GeometryReader { geo in
                    let pct = allCards.isEmpty ? 0 : CGFloat(unlockedCount) / CGFloat(allCards.count)
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppTheme.creamMid)
                        Capsule()
                            .fill(AppTheme.bronzeGold)
                            .frame(width: max(8, geo.size.width * pct))
                    }
                }
                .frame(height: 8)

                Text("每一次每日運勢、問題占卜或 Sala 親算抽到的牌，都會在這裡永久點亮收藏。")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SuitFilter.allCases) { item in
                    let selected = filter == item
                    Button {
                        HapticManager.lightTap()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            filter = item
                        }
                    } label: {
                        Text(item.rawValue)
                            .font(.system(size: 12.5, weight: selected ? .bold : .medium, design: .rounded))
                            .foregroundColor(selected ? .white : AppTheme.espressoInk)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                Capsule().fill(selected ? AppTheme.espressoInk : AppTheme.creamCard)
                            )
                            .overlay(
                                Capsule().strokeBorder(AppTheme.espressoInk.opacity(selected ? 0 : 0.18), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func galleryCell(card: TarotCard, isUnlocked: Bool) -> some View {
        Button {
            if isUnlocked {
                HapticManager.lightTap()
                inspectedCard = DrawnTarotCard(card: card, isReversed: false)
            } else {
                HapticManager.lightTap()
            }
        } label: {
            VStack(spacing: 6) {
                if isUnlocked {
                    TarotCardFaceView(card: card, isReversed: false, compact: true)
                        .aspectRatio(2.0 / 3.0, contentMode: .fit)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(AppTheme.creamMid)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(AppTheme.espressoInk.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            )
                        VStack(spacing: 6) {
                            SalaSunEyeEmblem(size: 24, color: AppTheme.espressoInk.opacity(0.22))
                            Text(card.romanNumeral)
                                .font(.system(size: 11, weight: .semibold, design: .serif))
                                .foregroundColor(AppTheme.textSecondary.opacity(0.55))
                        }
                    }
                    .aspectRatio(2.0 / 3.0, contentMode: .fit)
                }

                Text(isUnlocked ? (card.arcana == .major ? "\(card.romanNumeral) · 大牌" : "\(card.suit.displayName) · \(card.romanNumeral)") : "尚未相遇")
                    .font(.system(size: 11, weight: isUnlocked ? .semibold : .regular, design: .rounded))
                    .foregroundColor(isUnlocked ? AppTheme.textSecondary : AppTheme.textSecondary.opacity(0.6))
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }
}
