import SwiftUI

struct DailyFortuneView: View {
    @EnvironmentObject private var storage: ReadingStorage
    @EnvironmentObject private var profileStore: UserProfileStore
    @State private var drawnCard: DrawnTarotCard?
    @State private var isFlipped = false
    @State private var isDrawing = false
    @State private var isHolding = false
    @State private var holdProgress: CGFloat = 0
    @State private var holdTimer: Timer?
    @State private var showShareSheet = false
    @State private var zoomedCard: DrawnTarotCard?

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .tarot)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    VStack(spacing: 6) {
                        Text(storage.formattedTodayDisplay)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.sageAccent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(AppTheme.sageTint))

                        Text(isFlipped ? "今日韋特運勢牌" : "閉上眼，靜心放鬆幾秒鐘")
                            .font(.system(size: 23, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)

                        if !isFlipped {
                            Text("長按牌背靜心聚能，或點擊按鈕抽出今日運勢牌")
                                .font(.system(size: 13.5))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                    .padding(.top, 6)

                    // 3D 翻牌主視覺（未翻前支援長按聚能光環；翻開後支援點擊全螢幕賞牌）
                    ZStack {
                        if !isFlipped && holdProgress > 0.02 {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(AppTheme.sageAccent.opacity(0.45 + holdProgress * 0.45), lineWidth: 2 + holdProgress * 5)
                                .frame(width: 234 + holdProgress * 18, height: 344 + holdProgress * 18)
                                .blur(radius: 4)
                                .animation(.easeOut(duration: 0.12), value: holdProgress)
                        }

                        FlipCardView(isFlipped: isFlipped) {
                            TarotCardBackView()
                        } front: {
                            if let drawn = drawnCard {
                                TarotCardFaceView(card: drawn.card, isReversed: drawn.isReversed)
                            } else {
                                TarotCardBackView()
                            }
                        }
                        .frame(width: 220, height: 330)
                        .scaleEffect(isDrawing ? 0.94 : (isHolding ? 0.96 + holdProgress * 0.05 : 1.0))
                        .animation(.easeInOut(duration: 0.2), value: isDrawing)
                        .onTapGesture {
                            if isFlipped, let drawn = drawnCard {
                                HapticManager.lightTap()
                                zoomedCard = drawn
                            } else if !isFlipped {
                                drawTodayCard()
                            }
                        }
                        .onLongPressGesture(minimumDuration: 1.0, maximumDistance: 40, pressing: { pressing in
                            guard !isFlipped else { return }
                            if pressing {
                                startHoldRitual()
                            } else {
                                cancelHoldRitual()
                            }
                        }, perform: {
                            cancelHoldRitual()
                            drawTodayCard()
                        })
                    }

                    if !isFlipped {
                        VStack(spacing: 8) {
                            if isHolding {
                                Text("正在凝聚今日直覺能量...")
                                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppTheme.sageAccent)
                            }
                            Button("靜心抽取今日運勢牌") {
                                drawTodayCard()
                            }
                            .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.sageAccent))
                            .padding(.horizontal, 24)
                        }
                    } else if let drawn = drawnCard {
                        HStack(spacing: 10) {
                            Button {
                                HapticManager.lightTap()
                                zoomedCard = drawn
                            } label: {
                                Label("放大賞牌", systemImage: "magnifyingglass")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .background(Capsule().fill(AppTheme.creamCard))
                                    .overlay(Capsule().strokeBorder(AppTheme.espressoInk.opacity(0.22), lineWidth: 1))
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticManager.lightTap()
                                showShareSheet = true
                            } label: {
                                Label("分享 IG 限動卡", systemImage: "square.and.arrow.up")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 9)
                                    .background(Capsule().fill(AppTheme.sageAccent))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if isFlipped, let drawn = drawnCard {
                        fortuneDetailSection(drawn)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 36)
            }
        }
        .navigationTitle("每日運勢")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let existing = storage.todayDailyRecord?.drawnTarotCards.first {
                self.drawnCard = existing
                self.isFlipped = true
            }
        }
        .onDisappear {
            cancelHoldRitual()
        }
        .sheet(item: $zoomedCard) { card in
            TarotCardZoomSheet(drawn: card)
        }
        .sheet(isPresented: $showShareSheet) {
            if let drawn = drawnCard {
                let todayFortune = DailyScoreEngine.compute(
                    for: profileStore.displayName,
                    drawnCard: drawn,
                    birthDate: profileStore.profile?.birthDate
                )
                SalaStoryShareSheet(
                    payload: .dailyFortune(
                        drawn: drawn,
                        userName: profileStore.displayName,
                        score: todayFortune.score,
                        dateLabel: storage.todayDateString
                    )
                )
            }
        }
    }

    private func startHoldRitual() {
        isHolding = true
        holdProgress = 0.05
        HapticManager.lightTap()
        holdTimer?.invalidate()
        holdTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            Task { @MainActor in
                holdProgress = min(1.0, holdProgress + 0.055)
            }
        }
    }

    private func cancelHoldRitual() {
        holdTimer?.invalidate()
        holdTimer = nil
        isHolding = false
        holdProgress = 0
    }

    private func drawTodayCard() {
        guard !isFlipped else { return }
        HapticManager.mediumImpact()
        SoundEffectManager.shared.playShuffle()
        isDrawing = true

        let result = DeckRepository.shared.drawRandomTarotCard()
        drawnCard = result
        _ = storage.saveTodayDailyFortune(result)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            isDrawing = false
            HapticManager.cardFlip()
            SoundEffectManager.shared.playChime()
            withAnimation(.spring(response: 0.72, dampingFraction: 0.78)) {
                isFlipped = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                HapticManager.success()
            }
        }
    }

    @ViewBuilder
    private func fortuneDetailSection(_ drawn: DrawnTarotCard) -> some View {
        let meaning = drawn.activeMeaning

        VStack(spacing: 16) {
            // 標題與關鍵字（Sala 手繪視窗卡）
            SalaWindowCard(title: "@sala_tarot · 今日運勢", accentColor: AppTheme.sageAccent) {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(drawn.card.displayTitle) · \(drawn.orientationLabel)")
                            .font(.system(size: 20, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        Text("\(drawn.card.nameEN) ・ \(drawn.card.element)")
                            .font(.system(size: 12.5))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    FlowKeywordRow(keywords: meaning.keywords, accentColor: AppTheme.sageAccent, tintColor: AppTheme.sageTint)

                    Divider().background(AppTheme.subtleLine)

                    Text(meaning.dailyFortune)
                        .font(.system(size: 15))
                        .foregroundColor(AppTheme.textPrimary)
                        .lineSpacing(6)
                }
            }

            // 五維度運勢星級
            MysticalCardContainer {
                VStack(alignment: .leading, spacing: 12) {
                    Label("今日運勢指數", systemImage: "sparkles")
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)

                    RatingRow(title: "整體運勢", score: meaning.fortuneRatings.overall)
                    RatingRow(title: "感情人際", score: meaning.fortuneRatings.love)
                    RatingRow(title: "事業學業", score: meaning.fortuneRatings.career)
                    RatingRow(title: "財運資源", score: meaning.fortuneRatings.wealth)
                    RatingRow(title: "內在心境", score: meaning.fortuneRatings.mind)
                }
            }

            // 今日幸運提示與建議
            MysticalCardContainer {
                VStack(alignment: .leading, spacing: 14) {
                    Label("今日指引與幸運小秘訣", systemImage: "sun.max")
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("今日幸運色")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.textSecondary)
                        Text(meaning.luckyColor)
                            .font(.system(size: 14.5, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.sageAccent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.sageTint.opacity(0.65)))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("今日心語")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.textSecondary)
                        Text("「\(meaning.luckyMindset)」")
                            .font(.system(size: 15, weight: .semibold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                    }

                    Divider().background(AppTheme.subtleLine)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("薩拉牌靈建議")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(AppTheme.bronzeGold)
                        Text(meaning.advice)
                            .font(.system(size: 14.5))
                            .foregroundColor(AppTheme.textPrimary)
                            .lineSpacing(5)
                    }
                }
            }

            // 韋特塔羅牌面象徵小知識
            MysticalCardContainer(backgroundColor: AppTheme.cardSurfaceSoft) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("韋特塔羅小知識", systemImage: "eye")
                        .font(.system(size: 14, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.bronzeGold)

                    Text(drawn.card.symbolism)
                        .font(.system(size: 13.5))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineSpacing(5)
                }
            }

            Text("每日運勢牌於當日自動留存，明天凌晨 00:00 後可重新抽取新的一日指引喔～")
                .font(.system(size: 12))
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, 4)
        }
    }
}

struct FlowKeywordRow: View {
    let keywords: [String]
    var isAngel: Bool = false
    var accentColor: Color? = nil
    var tintColor: Color? = nil

    var body: some View {
        let fg = accentColor ?? (isAngel ? AppTheme.roseAccent : AppTheme.lavenderAccent)
        let bg = tintColor ?? (isAngel ? AppTheme.roseTint : AppTheme.lavenderTint)

        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(keywords, id: \.self) { keyword in
                    Text("# \(keyword)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(fg)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(bg))
                }
            }
        }
    }
}

private struct RatingRow: View {
    let title: String
    let score: Int

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 14))
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 72, alignment: .leading)

            HStack(spacing: 5) {
                ForEach(1...5, id: \.self) { index in
                    Image(systemName: index <= score ? "star.fill" : "star")
                        .font(.system(size: 13))
                        .foregroundColor(index <= score ? AppTheme.antiqueGold : AppTheme.subtleLine)
                }
            }

            Spacer()

            Text("\(score) / 5")
                .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                .foregroundColor(AppTheme.bronzeGold)
        }
    }
}
