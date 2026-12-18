import SwiftUI
import UIKit

/// Sala 風格塔羅牌正面：溫潤白紙留白裱框＋深咖細框＋正逆位標籤（優先呈現 AI 插畫，其餘呈現 @sala_tarot 粉彩線描風格）
struct TarotCardFaceView: View {
    let card: TarotCard
    let isReversed: Bool
    var compact: Bool = false

    private var hasCustomImage: Bool {
        UIImage(named: card.imageName) != nil
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let cornerRadius = max(12, w * 0.07)
            let inset = compact ? 4.0 : 7.0

            ZStack {
                // 奶油白卡紙底
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white)

                VStack(spacing: 0) {
                    // 頂部羅馬數字／花色與正逆位徽章（非精簡模式）
                    if !compact {
                        HStack {
                            Text(card.arcana == .major ? card.romanNumeral : card.suit.displayName)
                                .font(.system(size: 11.5, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.espressoInk)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(AppTheme.creamMid))
                                .overlay(Capsule().stroke(AppTheme.espressoInk.opacity(0.25), lineWidth: 0.8))

                            Spacer()

                            Text(isReversed ? "逆位" : "正位")
                                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                .foregroundColor(isReversed ? AppTheme.roseAccent : AppTheme.sageAccent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(isReversed ? AppTheme.roseTint : AppTheme.sageTint))
                        }
                        .padding(.horizontal, 9)
                        .padding(.top, 8)
                        .padding(.bottom, 5)
                    }

                    // 中央主牌面畫框（逆位旋轉 180°；使用 Color.clear + overlay 防止 scaledToFill 撐爆 VStack 高度）
                    Color.clear
                        .overlay {
                            if hasCustomImage {
                                Image(card.imageName)
                                    .resizable()
                                    .scaledToFill()
                                    .rotationEffect(.degrees(isReversed ? 180 : 0))
                            } else {
                                SalaTarotIllustrationView(card: card)
                                    .rotationEffect(.degrees(isReversed ? 180 : 0))
                            }
                        }
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: max(8, cornerRadius - 4), style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: max(8, cornerRadius - 4), style: .continuous)
                                .strokeBorder(AppTheme.espressoInk.opacity(0.32), lineWidth: 1)
                        )
                        .padding(.horizontal, inset)
                        .padding(.top, compact ? inset : 0)

                    // 底部 Sala 風格清晰牌名區
                    VStack(spacing: compact ? 1 : 2) {
                        Text(card.nameZH)
                            .font(.system(size: compact ? 12 : 16, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        if !compact {
                            Text(card.nameEN.uppercased())
                                .font(.system(size: 9, weight: .medium, design: .serif))
                                .tracking(1.5)
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, compact ? 5 : 8)
                    .padding(.horizontal, 6)
                }

                // 外框深咖細邊
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.espressoInk.opacity(0.45), lineWidth: compact ? 1.2 : 1.6)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .shadow(color: AppTheme.espressoInk.opacity(0.12), radius: compact ? 5 : 14, x: 0, y: compact ? 3 : 8)
        }
        .aspectRatio(2.0 / 3.0, contentMode: .fit)
    }
}

/// Sala 風格塔羅牌背面（奶油紙底＋太陽全視之眼）
struct TarotCardBackView: View {
    var compact: Bool = false

    private var hasCustomBack: Bool {
        UIImage(named: "tarot_back") != nil
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let cornerRadius = max(10, w * 0.07)

            ZStack {
                if hasCustomBack {
                    Image("tarot_back")
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [AppTheme.creamTop, AppTheme.lavenderTint.opacity(0.45), AppTheme.creamBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    RoundedRectangle(cornerRadius: max(7, cornerRadius - 4), style: .continuous)
                        .strokeBorder(AppTheme.espressoInk.opacity(0.32), lineWidth: 1)
                        .padding(compact ? 4 : 9)

                    VStack(spacing: compact ? 6 : 14) {
                        Image(systemName: "moon.stars")
                            .font(.system(size: compact ? 11 : 18))
                            .foregroundColor(AppTheme.bronzeGold)

                        SalaSunEyeEmblem(size: compact ? 32 : 70, color: AppTheme.bronzeGold)

                        if !compact {
                            Text("S A L A")
                                .font(.system(size: 11, weight: .semibold, design: .serif))
                                .tracking(3.5)
                                .foregroundColor(AppTheme.espressoInk.opacity(0.75))
                        }
                    }
                }

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.espressoInk.opacity(0.42), lineWidth: compact ? 1.2 : 1.6)
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: AppTheme.espressoInk.opacity(0.11), radius: compact ? 4 : 12, x: 0, y: compact ? 3 : 7)
        }
        .aspectRatio(2.0 / 3.0, contentMode: .fit)
    }
}

/// Sala 風格天使建議牌正面（柔霧粉杏奶油＋細緻金咖手繪框）
struct AngelCardFaceView: View {
    let card: AngelCard
    var compact: Bool = false

    private var hasCustomImage: Bool {
        UIImage(named: card.imageName) != nil
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let cornerRadius = max(14, w * 0.075)

            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white)

                VStack(spacing: 0) {
                    if !compact {
                        HStack {
                            Text("SALA ANGEL · NO.\(String(format: "%02d", card.number))")
                                .font(.system(size: 9.5, weight: .semibold, design: .serif))
                                .tracking(1.4)
                                .foregroundColor(AppTheme.roseAccent)
                            Spacer()
                            Image(systemName: "sparkles")
                                .font(.system(size: 11))
                                .foregroundColor(AppTheme.antiqueGold)
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 10)
                        .padding(.bottom, 6)
                    }

                    Color.clear
                        .overlay {
                            if hasCustomImage {
                                Image(card.imageName)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                SalaAngelIllustrationView(card: card)
                            }
                        }
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: max(9, cornerRadius - 5), style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: max(9, cornerRadius - 5), style: .continuous)
                                .strokeBorder(AppTheme.roseSoft.opacity(0.55), lineWidth: 1)
                        )
                        .padding(.horizontal, compact ? 5 : 8)
                        .padding(.top, compact ? 5 : 0)

                    VStack(spacing: compact ? 1 : 3) {
                        Text(card.titleZH)
                            .font(.system(size: compact ? 12 : 17, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)

                        if !compact {
                            Text(card.titleEN.uppercased())
                                .font(.system(size: 9, weight: .medium, design: .serif))
                                .tracking(1.5)
                                .foregroundColor(AppTheme.roseAccent.opacity(0.8))
                        }
                    }
                    .padding(.vertical, compact ? 6 : 10)
                    .padding(.horizontal, 10)
                }

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.roseSoft.opacity(0.75), lineWidth: compact ? 1.3 : 1.8)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .shadow(color: AppTheme.roseAccent.opacity(0.13), radius: compact ? 5 : 16, x: 0, y: compact ? 3 : 8)
        }
        .aspectRatio(2.0 / 3.0, contentMode: .fit)
    }
}

/// Sala 風格天使建議牌背面
struct AngelCardBackView: View {
    var compact: Bool = false

    private var hasCustomBack: Bool {
        UIImage(named: "angel_back") != nil
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let cornerRadius = max(12, w * 0.075)

            ZStack {
                if hasCustomBack {
                    Image("angel_back")
                        .resizable()
                        .scaledToFill()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [AppTheme.angelTop, AppTheme.roseTint.opacity(0.65), AppTheme.warmYellowTint.opacity(0.45)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    RoundedRectangle(cornerRadius: max(8, cornerRadius - 4), style: .continuous)
                        .strokeBorder(AppTheme.roseSoft.opacity(0.65), lineWidth: 1)
                        .padding(compact ? 4 : 10)

                    VStack(spacing: 10) {
                        Image(systemName: "sparkles")
                            .font(.system(size: compact ? 16 : 28))
                            .foregroundColor(AppTheme.roseAccent)
                        Text("SALA ANGEL")
                            .font(.system(size: compact ? 9 : 11.5, weight: .semibold, design: .serif))
                            .tracking(3)
                            .foregroundColor(AppTheme.espressoInk.opacity(0.75))
                    }
                }

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(AppTheme.roseSoft.opacity(0.75), lineWidth: compact ? 1.3 : 1.8)
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: AppTheme.roseAccent.opacity(0.13), radius: 14, x: 0, y: 8)
        }
        .aspectRatio(2.0 / 3.0, contentMode: .fit)
    }
}

// MARK: - 復刻 @sala_tarot 粉彩線描插畫牌面（無 AI 圖時呈現高度一致的清新靈性插畫）

private struct SalaTarotIllustrationView: View {
    let card: TarotCard

    private var washColor: Color {
        if card.arcana == .minor {
            switch card.suit {
            case .wands: return AppTheme.warmYellowTint
            case .cups: return AppTheme.lavenderTint
            case .swords: return Color(red: 0.90, green: 0.93, blue: 0.96)
            case .pentacles: return AppTheme.sageTint
            case .none: return AppTheme.creamMid
            }
        }
        switch card.number {
        case 2, 17, 18: return AppTheme.lavenderTint
        case 3, 7, 14: return AppTheme.sageTint
        case 6, 11, 15: return AppTheme.roseTint
        case 19, 20, 21: return AppTheme.warmYellowTint
        default: return AppTheme.creamMid
        }
    }

    private var accentInk: Color {
        if card.arcana == .minor {
            switch card.suit {
            case .wands: return AppTheme.bronzeGold
            case .cups: return AppTheme.lavenderAccent
            case .swords: return Color(red: 0.35, green: 0.44, blue: 0.54)
            case .pentacles: return AppTheme.sageAccent
            case .none: return AppTheme.bronzeGold
            }
        }
        switch card.number {
        case 2, 17, 18: return AppTheme.lavenderAccent
        case 3, 7, 14: return AppTheme.sageAccent
        case 6, 11, 15: return AppTheme.roseAccent
        default: return AppTheme.bronzeGold
        }
    }

    private var symbolName: String {
        if card.arcana == .minor {
            switch card.suit {
            case .wands: return "flame"
            case .cups: return "drop"
            case .swords: return "wind"
            case .pentacles: return "leaf"
            case .none: return "sparkles"
            }
        }
        switch card.number {
        case 0: return "wind"
        case 1: return "wand.and.stars"
        case 2: return "moon.fill"
        case 3: return "crown.fill"
        case 4: return "shield.lefthalf.filled"
        case 5: return "key.fill"
        case 6: return "heart.fill"
        case 7: return "star.circle.fill"
        case 8: return "infinity"
        case 9: return "lamp.desk.fill"
        case 10: return "gearshape.2.fill"
        case 11: return "scalemass.fill"
        case 12: return "leaf.fill"
        case 13: return "sunrise.fill"
        case 14: return "drop.fill"
        case 15: return "flame.fill"
        case 16: return "bolt.fill"
        case 17: return "sparkles"
        case 18: return "moon.stars.fill"
        case 19: return "sun.max.fill"
        case 20: return "bell.and.waves.left.and.right.fill"
        case 21: return "globe.asia.australia.fill"
        default: return "sparkles"
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height

            ZStack {
                LinearGradient(colors: [AppTheme.creamTop, washColor], startPoint: .top, endPoint: .bottom)

                // 細緻星象點綴
                Image(systemName: "sparkle")
                    .font(.system(size: w * 0.07))
                    .foregroundColor(accentInk.opacity(0.45))
                    .position(x: w * 0.22, y: h * 0.22)

                Image(systemName: "sparkle")
                    .font(.system(size: w * 0.055))
                    .foregroundColor(AppTheme.antiqueGold.opacity(0.65))
                    .position(x: w * 0.80, y: h * 0.28)

                // @sala_tarot 經典圓形徽章外圈
                Circle()
                    .fill(Color.white.opacity(0.75))
                    .frame(width: w * 0.68, height: w * 0.68)
                    .overlay(
                        Circle()
                            .strokeBorder(accentInk.opacity(0.65), lineWidth: 1.5)
                    )

                Circle()
                    .strokeBorder(AppTheme.espressoInk.opacity(0.28), style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                    .frame(width: w * 0.54, height: w * 0.54)

                Image(systemName: symbolName)
                    .font(.system(size: w * 0.22, weight: .light))
                    .foregroundColor(accentInk)
            }
        }
    }
}

private struct SalaAngelIllustrationView: View {
    let card: AngelCard

    private var themeColors: [Color] {
        switch card.theme {
        case "healing": return [AppTheme.creamTop, AppTheme.lavenderTint]
        case "courage": return [AppTheme.creamTop, AppTheme.warmYellowTint]
        case "clarity": return [AppTheme.creamTop, AppTheme.sageTint]
        case "peace": return [AppTheme.creamTop, Color(red: 0.90, green: 0.94, blue: 0.96)]
        case "love": return [AppTheme.creamTop, AppTheme.roseTint]
        case "release": return [AppTheme.creamTop, AppTheme.lavenderTint.opacity(0.75)]
        case "protection": return [AppTheme.creamTop, AppTheme.warmYellowTint.opacity(0.8)]
        default: return [AppTheme.creamTop, AppTheme.roseTint.opacity(0.75)]
        }
    }

    private var themeAccent: Color {
        switch card.theme {
        case "healing", "release": return AppTheme.lavenderAccent
        case "clarity": return AppTheme.sageAccent
        case "love", "renewal": return AppTheme.roseAccent
        default: return AppTheme.bronzeGold
        }
    }

    private var themeSymbol: String {
        switch card.theme {
        case "healing": return "leaf.circle"
        case "courage": return "sun.horizon"
        case "clarity": return "safari"
        case "peace": return "moon.stars"
        case "love": return "heart"
        case "release": return "wind"
        case "protection": return "shield.checkered"
        default: return "sunrise"
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width

            ZStack {
                LinearGradient(colors: themeColors, startPoint: .top, endPoint: .bottom)

                Circle()
                    .fill(Color.white.opacity(0.78))
                    .frame(width: w * 0.66, height: w * 0.66)
                    .overlay(
                        Circle()
                            .strokeBorder(themeAccent.opacity(0.55), lineWidth: 1.4)
                    )

                Circle()
                    .strokeBorder(AppTheme.antiqueGold.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                    .frame(width: w * 0.52, height: w * 0.52)

                Image(systemName: themeSymbol)
                    .font(.system(size: w * 0.22, weight: .light))
                    .foregroundColor(themeAccent)
            }
        }
    }
}
