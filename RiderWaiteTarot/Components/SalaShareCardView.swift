import SwiftUI
import UIKit

/// 可一鍵分享或存圖的 9:16 `@sala_tarot` IG Story 奶油美圖分享卡類型
enum SalaShareCardPayload {
    case dailyFortune(drawn: DrawnTarotCard, userName: String, score: Int, dateLabel: String)
    case angelGuidance(card: AngelCard, userName: String, dateLabel: String)
    case natalChart(chart: NatalChart, userName: String)
    case weeklySummary(summary: WeeklySummary, userName: String)
}

/// 渲染成高解析 1080×1920（360×640 @3x）IG Story 圖片並開啟 iOS 原生分享表單（支援存相簿／分享到 Instagram 限動）
struct SalaStoryShareSheet: View {
    let payload: SalaShareCardPayload
    @Environment(\.dismiss) private var dismiss
    @State private var renderedImage: UIImage?
    @State private var savedToast = false

    var body: some View {
        NavigationStack {
            ZStack {
                StarfieldBackgroundView(mode: .tarot)

                VStack(spacing: 16) {
                    Text("9:16 Instagram 限動分享卡預覽")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)

                    SalaStoryCardCanvas(payload: payload)
                        .frame(width: 270, height: 480)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(AppTheme.espressoInk.opacity(0.2), lineWidth: 1)
                        )
                        .shadow(color: AppTheme.espressoInk.opacity(0.14), radius: 18, y: 10)

                    if let uiImage = renderedImage {
                        let swiftImage = Image(uiImage: uiImage)
                        HStack(spacing: 12) {
                            ShareLink(
                                item: swiftImage,
                                preview: SharePreview("Sala · @sala_tarot 專屬指引卡", image: swiftImage)
                            ) {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.up")
                                    Text("分享到 IG 限動 / 傳給朋友")
                                }
                                .font(.system(size: 14.5, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .fill(AppTheme.espressoInk)
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                    } else {
                        ProgressView("正在繪製高清分享卡...")
                            .tint(AppTheme.bronzeGold)
                    }

                    if savedToast {
                        Text("已準備好高清 9:16 圖片，可在分享選單點選「儲存影像」或直接發佈限動")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.sageAccent)
                    }
                }
                .padding(.vertical, 12)
            }
            .navigationTitle("分享專屬美圖")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .foregroundColor(AppTheme.espressoInk)
                }
            }
            .task {
                renderHighResImage()
            }
        }
    }

    @MainActor
    private func renderHighResImage() {
        let canvas = SalaStoryCardCanvas(payload: payload)
            .frame(width: 360, height: 640)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 3.0 // 輸出 1080 × 1920 高清 9:16 圖片
        renderedImage = renderer.uiImage
        savedToast = renderedImage != nil
    }
}

/// 9:16 `@sala_tarot` 奶油手繪視窗風格畫布
struct SalaStoryCardCanvas: View {
    let payload: SalaShareCardPayload

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#FDFBF7"), Color(hex: "#F4EFE6")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // 溫柔角落裝飾光暈
            Circle()
                .fill(AppTheme.sageTint.opacity(0.65))
                .frame(width: 220, height: 220)
                .blur(radius: 45)
                .offset(x: -110, y: -220)

            Circle()
                .fill(AppTheme.roseTint.opacity(0.55))
                .frame(width: 240, height: 240)
                .blur(radius: 50)
                .offset(x: 120, y: 230)

            VStack(spacing: 14) {
                // 頂部 Sala 品牌字標
                HStack(spacing: 8) {
                    SalaSunEyeEmblem(size: 24, color: AppTheme.bronzeGold)
                    Text("SALA")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .tracking(4)
                        .foregroundColor(AppTheme.espressoInk)
                }
                .padding(.top, 22)

                // 中央手繪視窗主體
                VStack(spacing: 0) {
                    HStack(spacing: 5) {
                        Circle().fill(AppTheme.espressoInk).frame(width: 6, height: 6)
                        Circle().stroke(AppTheme.espressoInk.opacity(0.55), lineWidth: 1).frame(width: 6, height: 6)
                        Circle().stroke(AppTheme.espressoInk.opacity(0.55), lineWidth: 1).frame(width: 6, height: 6)
                        Spacer()
                        Text(windowTitle)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(AppTheme.espressoInk.opacity(0.16)).frame(height: 1)
                    }

                    contentBody
                        .padding(18)
                }
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color(hex: "#FFFEFB"))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(AppTheme.espressoInk.opacity(0.28), lineWidth: 1.2)
                        )
                )
                .padding(.horizontal, 20)

                Spacer(minLength: 4)

                // 底部優雅浮水印
                VStack(spacing: 3) {
                    Text("@sala_tarot · Sala App")
                        .font(.system(size: 11.5, weight: .bold, design: .serif))
                        .tracking(1.2)
                        .foregroundColor(AppTheme.espressoInk.opacity(0.75))
                    Text("鹽和她的治癒者 · 塔羅・星盤・天使指引")
                        .font(.system(size: 9.5, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)
                }
                .padding(.bottom, 22)
            }
        }
    }

    private var windowTitle: String {
        switch payload {
        case .dailyFortune(_, _, _, let date): return "每日運勢 · \(date)"
        case .angelGuidance(_, _, let date): return "天使建議牌 · \(date)"
        case .natalChart: return "個人本命星盤三巨頭"
        case .weeklySummary(let summary, _): return "每週心語 · \(summary.weekRangeTitle)"
        }
    }

    @ViewBuilder
    private var contentBody: some View {
        switch payload {
        case .dailyFortune(let drawn, let userName, let score, _):
            VStack(spacing: 12) {
                TarotCardFaceView(card: drawn.card, isReversed: drawn.isReversed, compact: false)
                    .frame(width: 148, height: 222)
                    .shadow(color: AppTheme.espressoInk.opacity(0.12), radius: 10, y: 6)

                HStack(spacing: 8) {
                    Text("\(drawn.card.nameZH) · \(drawn.orientationLabel)")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                    Text("\(score)分")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(AppTheme.sageAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(AppTheme.sageTint))
                }

                Text("「\(drawn.activeMeaning.luckyMindset)」")
                    .font(.system(size: 13.5, weight: .semibold, design: .serif))
                    .foregroundColor(AppTheme.bronzeGold)
                    .multilineTextAlignment(.center)

                Text(drawn.activeMeaning.dailyFortune)
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3.5)
                    .lineLimit(4)

                if !userName.isEmpty {
                    Text("獻給今日的 \(userName) · 幸運色 \(drawn.activeMeaning.luckyColor)")
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.85))
                }
            }

        case .angelGuidance(let card, let userName, _):
            VStack(spacing: 12) {
                AngelCardFaceView(card: card)
                    .frame(width: 146, height: 210)
                    .shadow(color: AppTheme.roseAccent.opacity(0.16), radius: 10, y: 6)

                Text(card.titleZH)
                    .font(.system(size: 19, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)

                Text("「\(card.affirmation)」")
                    .font(.system(size: 14, weight: .semibold, design: .serif))
                    .foregroundColor(AppTheme.roseAccent)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)

                Text("今日微行動：\(card.smallAction)")
                    .font(.system(size: 11.5))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .lineLimit(3)

                if !userName.isEmpty {
                    Text("致 \(userName) 的天使溫柔擁抱")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.85))
                }
            }

        case .natalChart(let chart, let userName):
            VStack(spacing: 14) {
                Text("\(userName.isEmpty ? "我" : userName) 的靈魂星盤")
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)

                VStack(spacing: 10) {
                    sharePlanetRow(title: "太陽星座", value: "\(chart.sun.sign.symbol) \(chart.sun.sign.nameZH)", sub: "核心光芒 · \(chart.sun.sign.element.rawValue)", tint: AppTheme.sageTint, accent: AppTheme.sageAccent)
                    sharePlanetRow(title: "月亮星座", value: "\(chart.moon.sign.symbol) \(chart.moon.sign.nameZH)", sub: "內在安全感與情緒", tint: AppTheme.lavenderTint, accent: AppTheme.lavenderAccent)
                    if let rising = chart.rising {
                        sharePlanetRow(title: "上升星座", value: "\(rising.sign.symbol) \(rising.sign.nameZH)", sub: "外在氣場與第一印象", tint: AppTheme.roseTint, accent: AppTheme.roseAccent)
                    } else {
                        sharePlanetRow(title: "金星星座", value: "\(chart.venus.sign.symbol) \(chart.venus.sign.nameZH)", sub: "戀愛頻率與審美偏好", tint: AppTheme.roseTint, accent: AppTheme.roseAccent)
                    }
                }

                Text(chart.personalSummary)
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3.5)
                    .lineLimit(4)
            }

        case .weeklySummary(let summary, let userName):
            VStack(spacing: 14) {
                Text("本週平均能量 \(summary.averageScore) 分")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(AppTheme.sageAccent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppTheme.sageTint))

                Text("「\(summary.headline)」")
                    .font(.system(size: 18, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)

                Text(summary.outcomePromise)
                    .font(.system(size: 12.5))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .lineLimit(6)

                Divider().overlay(AppTheme.cardBorder)

                Text(summary.closingNote)
                    .font(.system(size: 12, weight: .semibold, design: .serif))
                    .foregroundColor(AppTheme.bronzeGold)
                    .multilineTextAlignment(.center)

                if !userName.isEmpty {
                    Text("給認真生活的 \(userName)")
                        .font(.system(size: 10.5))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.85))
                }
            }
        }
    }

    private func sharePlanetRow(title: String, value: String, sub: String, tint: Color, accent: Color) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(accent)
                Text(sub)
                    .font(.system(size: 10))
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .serif))
                .foregroundColor(AppTheme.espressoInk)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(tint.opacity(0.65)))
    }
}
