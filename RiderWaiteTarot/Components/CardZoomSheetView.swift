import SwiftUI

/// 全螢幕放大賞牌彈窗（支援點擊任意大牌／小牌近距離欣賞手繪插畫與核心牌義）
struct TarotCardZoomSheet: View {
    let drawn: DrawnTarotCard
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                StarfieldBackgroundView(mode: .tarot)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        TarotCardFaceView(card: drawn.card, isReversed: drawn.isReversed, compact: false)
                            .frame(width: 246, height: 370)
                            .shadow(color: AppTheme.espressoInk.opacity(0.16), radius: 18, y: 10)
                            .padding(.top, 8)

                        HStack(spacing: 8) {
                            Text(drawn.card.arcana == .major ? "大阿爾克那" : "小阿爾克那 · \(drawn.card.suit.displayName)")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(AppTheme.bronzeGold)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(AppTheme.warmYellowTint))

                            Text(drawn.card.element)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(AppTheme.sageAccent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(AppTheme.sageTint))
                        }

                        MysticalCardContainer(borderColor: AppTheme.antiqueGold.opacity(0.35)) {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("牌面象徵")
                                    .font(.system(size: 14, weight: .bold, design: .serif))
                                    .foregroundColor(AppTheme.espressoInk)
                                Text(drawn.card.symbolism)
                                    .font(.system(size: 13.5))
                                    .foregroundColor(AppTheme.textSecondary)
                                    .lineSpacing(4)

                                Divider().overlay(AppTheme.cardBorder)

                                Text("\(drawn.orientationLabel)核心訊息")
                                    .font(.system(size: 14, weight: .bold, design: .serif))
                                    .foregroundColor(AppTheme.espressoInk)
                                Text(drawn.activeMeaning.summary)
                                    .font(.system(size: 14))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .lineSpacing(4)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
            }
            .navigationTitle("牌面細節")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppTheme.espressoInk)
                }
            }
        }
    }
}

/// 遠端實拍照片全螢幕放大瀏覽器（用於 Sala 親算實拍照、每月點蠟燭燭火實拍照）
struct RemotePhotoZoomSheet: View {
    let url: URL
    let title: String
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1.0

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#1F1916").ignoresSafeArea()

                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let img):
                        img.resizable()
                            .scaledToFit()
                            .scaleEffect(scale)
                            .gesture(
                                MagnificationGesture()
                                    .onChanged { value in
                                        scale = min(max(value, 1.0), 3.5)
                                    }
                                    .onEnded { _ in
                                        if scale < 1.05 {
                                            withAnimation(.spring()) { scale = 1.0 }
                                        }
                                    }
                            )
                            .onTapGesture(count: 2) {
                                withAnimation(.spring()) {
                                    scale = scale > 1.2 ? 1.0 : 2.2
                                }
                            }
                    case .failure:
                        VStack(spacing: 10) {
                            Image(systemName: "photo")
                                .font(.system(size: 32))
                                .foregroundColor(.white.opacity(0.6))
                            Text("照片暫時無法載入")
                                .font(.system(size: 14))
                                .foregroundColor(.white.opacity(0.75))
                        }
                    default:
                        ProgressView().tint(.white)
                    }
                }
                .padding()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("關閉") { dismiss() }
                        .foregroundColor(.white)
                }
            }
        }
    }
}
