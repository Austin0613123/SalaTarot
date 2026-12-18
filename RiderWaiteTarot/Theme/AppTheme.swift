import SwiftUI

/// @sala_tarot（Sala 薩拉）專屬奶油極簡治癒系設計系統
enum AppTheme {
    // 奶油紙張底色系
    static let creamTop = Color(red: 0.992, green: 0.986, blue: 0.969)      // #FDFBF7
    static let creamMid = Color(red: 0.980, green: 0.973, blue: 0.949)      // #FAF8F2
    static let creamBottom = Color(red: 0.961, green: 0.951, blue: 0.922)   // #F5F2EB

    // 卡片純白與暖米表面
    static let cardSurface = Color.white
    static let cardSurfaceSoft = Color(red: 0.988, green: 0.982, blue: 0.965)
    static let creamCard = Color(red: 0.988, green: 0.982, blue: 0.965)
    static let cardSurfaceHighlight = Color(red: 0.972, green: 0.961, blue: 0.933)

    // 品牌核心墨色與線條（源自 @sala_tarot 置頂服務卡與手繪視窗框）
    static let espressoInk = Color(red: 0.243, green: 0.184, blue: 0.149)   // #3E2F26
    static let textPrimary = Color(red: 0.196, green: 0.165, blue: 0.145)   // #322A25
    static let textSecondary = Color(red: 0.467, green: 0.431, blue: 0.396) // #776E65
    static let subtleLine = Color(red: 0.847, green: 0.835, blue: 0.812)    // #D8D5CF
    static let cardBorder = Color(red: 0.847, green: 0.835, blue: 0.812)
    static let softGoldStroke = Color(red: 0.243, green: 0.184, blue: 0.149).opacity(0.24)

    // 品牌古銅金／橄欖金（源自 SALA 太陽全視之眼頭像）
    static let antiqueGold = Color(red: 0.659, green: 0.608, blue: 0.431)   // #A89B6E
    static let bronzeGold = Color(red: 0.420, green: 0.380, blue: 0.278)    // #6B6147
    static let champagneGold = Color(red: 0.851, green: 0.773, blue: 0.545) // #D9C58B
    static let warmYellowTint = Color(red: 0.965, green: 0.933, blue: 0.835)

    // 三大主題代表色（源自 @sala_tarot 貼文圓形徽章與精選動態）
    // 1. 每日運勢：森林鼠尾草綠
    static let sageAccent = Color(red: 0.235, green: 0.412, blue: 0.212)    // #3C6936
    static let sageTint = Color(red: 0.914, green: 0.945, blue: 0.902)      // #E9F1E6

    // 2. 問題占卜：柔霧薰衣草紫 + 橄欖灰褐
    static let lavenderAccent = Color(red: 0.502, green: 0.412, blue: 0.588)// #806996
    static let lavenderTint = Color(red: 0.937, green: 0.914, blue: 0.961)  // #EFE9F5
    static let oliveTaupe = Color(red: 0.420, green: 0.416, blue: 0.322)    // #6B6A52

    // 3. 天使建議牌：玫瑰豆沙粉 + 暖杏奶油
    static let roseAccent = Color(red: 0.686, green: 0.275, blue: 0.306)    // #AF464E
    static let roseSoft = Color(red: 0.855, green: 0.616, blue: 0.647)      // #DA9DA5
    static let roseTint = Color(red: 0.980, green: 0.918, blue: 0.925)      // #FAEAE C
    static let angelTop = Color(red: 0.996, green: 0.976, blue: 0.969)
    static let angelMid = Color(red: 0.984, green: 0.957, blue: 0.949)
    static let angelBottom = Color(red: 0.965, green: 0.937, blue: 0.941)

    static let salaInstagramURL = URL(string: "https://www.instagram.com/sala_tarot/")!

    static var tarotBackgroundGradient: LinearGradient {
        LinearGradient(
            colors: [creamTop, creamMid, creamBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var angelBackgroundGradient: LinearGradient {
        LinearGradient(
            colors: [angelTop, angelMid, angelBottom],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var goldGradient: LinearGradient {
        LinearGradient(
            colors: [bronzeGold, antiqueGold, Color(red: 0.54, green: 0.48, blue: 0.34)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

/// 復刻 @sala_tarot 標誌性手繪瀏覽器視窗卡片（● ○ ○ 頂列 + 深咖細框 + 溫潤白底）
struct SalaWindowCard<Content: View>: View {
    var title: String? = nil
    var accentColor: Color = AppTheme.espressoInk
    var showWindowDots: Bool = true
    var fillColor: Color = AppTheme.cardSurface
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if showWindowDots {
                HStack(spacing: 6) {
                    Circle()
                        .fill(accentColor)
                        .frame(width: 7, height: 7)
                    Circle()
                        .strokeBorder(accentColor.opacity(0.75), lineWidth: 1.1)
                        .frame(width: 7, height: 7)
                    Circle()
                        .strokeBorder(accentColor.opacity(0.75), lineWidth: 1.1)
                        .frame(width: 7, height: 7)

                    if let title {
                        Spacer()
                        Text(title)
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundColor(accentColor.opacity(0.85))
                    } else {
                        Spacer()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(fillColor)

                Rectangle()
                    .fill(accentColor.opacity(0.28))
                    .frame(height: 1)
            }

            content
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(fillColor)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(accentColor.opacity(0.35), lineWidth: 1.2)
        )
        .shadow(color: AppTheme.espressoInk.opacity(0.06), radius: 12, x: 0, y: 6)
    }
}

/// 向下相容舊卡片容器命名，統一呈現 Sala 溫暖極簡風格
struct MysticalCardContainer<Content: View>: View {
    var borderColor: Color = AppTheme.espressoInk.opacity(0.26)
    var backgroundColor: Color = AppTheme.cardSurface
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: 1.1)
                    )
                    .shadow(color: AppTheme.espressoInk.opacity(0.06), radius: 12, x: 0, y: 6)
            )
    }
}

/// Sala 品牌主按鈕（溫潤深咖／柔粉玫瑰／鼠尾草綠）
struct GoldPrimaryButtonStyle: ButtonStyle {
    var isAngelStyle: Bool = false
    var accentColor: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        let baseColor = accentColor ?? (isAngelStyle ? AppTheme.roseAccent : AppTheme.espressoInk)
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundColor(Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(baseColor)
                    .shadow(color: baseColor.opacity(configuration.isPressed ? 0.10 : 0.24), radius: 10, x: 0, y: 5)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

/// Sala 標誌性「太陽光芒＋全視之眼」向量徽章
struct SalaSunEyeEmblem: View {
    var size: CGFloat = 52
    var color: Color = AppTheme.bronzeGold

    var body: some View {
        ZStack {
            // 16 道交錯光芒
            ForEach(0..<16, id: \.self) { index in
                let isLong = index % 2 == 0
                Capsule()
                    .fill(color.opacity(isLong ? 0.85 : 0.55))
                    .frame(width: max(1.2, size * 0.032), height: isLong ? size * 0.22 : size * 0.13)
                    .offset(y: -size * (isLong ? 0.39 : 0.34))
                    .rotationEffect(.degrees(Double(index) * 22.5))
            }

            // 太陽核心圓環
            Circle()
                .fill(AppTheme.creamTop)
                .frame(width: size * 0.54, height: size * 0.54)
                .overlay(
                    Circle()
                        .strokeBorder(color, lineWidth: max(1.2, size * 0.03))
                )

            // 全視之眼
            Image(systemName: "eye")
                .font(.system(size: size * 0.24, weight: .medium))
                .foregroundColor(color)
        }
        .frame(width: size, height: size)
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: UInt64
        switch cleaned.count {
        case 6:
            (r, g, b) = ((int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (250, 248, 242)
        }
        self.init(
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0
        )
    }
}
