import SwiftUI

struct AngelGuidanceView: View {
    @EnvironmentObject private var storage: ReadingStorage
    @EnvironmentObject private var profileStore: UserProfileStore

    @State private var selectedMood: WorryMood = .open
    @State private var drawnAngel: AngelCard?
    @State private var isFlipped = false
    @State private var isDrawing = false
    @State private var showShareSheet = false

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .angel)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    VStack(spacing: 7) {
                        Text("心語 · 天使建議牌")
                            .font(.system(size: 24, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)

                        Text(isFlipped ? "獻給此刻正在努力生活的你" : "關於今天人生的苦惱，抽一張天使卡聽聽溫柔的建議喔～")
                            .font(.system(size: 13.5))
                            .foregroundColor(AppTheme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 6)

                    if !isFlipped {
                        moodSelectorSection
                    }

                    // 天使卡 3D 翻牌區
                    Button {
                        if !isFlipped {
                            drawAngelCard()
                        }
                    } label: {
                        FlipCardView(isFlipped: isFlipped) {
                            AngelCardBackView()
                        } front: {
                            if let card = drawnAngel {
                                AngelCardFaceView(card: card)
                            } else {
                                AngelCardBackView()
                            }
                        }
                        .frame(width: 224, height: 336)
                        .scaleEffect(isDrawing ? 0.94 : 1.0)
                        .animation(.easeInOut(duration: 0.2), value: isDrawing)
                    }
                    .buttonStyle(.plain)
                    .disabled(isFlipped)

                    if !isFlipped {
                        Button("抽取今日天使建議牌") {
                            drawAngelCard()
                        }
                        .buttonStyle(GoldPrimaryButtonStyle(isAngelStyle: true))
                        .padding(.horizontal, 24)
                    }

                    if isFlipped, let card = drawnAngel {
                        angelMessageSection(card)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("天使建議牌")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showShareSheet) {
            if let card = drawnAngel {
                SalaStoryShareSheet(
                    payload: .angelGuidance(
                        card: card,
                        userName: profileStore.displayName,
                        dateLabel: storage.todayDateString
                    )
                )
            }
        }
    }

    private var moodSelectorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今天心裡最在意的是什麼？（選填）")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(AppTheme.roseAccent)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(WorryMood.allCases) { mood in
                        let isSelected = selectedMood == mood
                        Button {
                            HapticManager.lightTap()
                            selectedMood = mood
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: mood.symbolName)
                                    .font(.system(size: 12))
                                Text(mood.rawValue)
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                            }
                            .foregroundColor(isSelected ? .white : AppTheme.espressoInk)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(
                                    isSelected ? AppTheme.roseAccent : Color.white
                                )
                            )
                            .overlay(
                                Capsule().stroke(AppTheme.roseSoft.opacity(0.7), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func angelMessageSection(_ card: AngelCard) -> some View {
        VStack(spacing: 16) {
            // 核心肯定句
            SalaWindowCard(title: card.angelName, accentColor: AppTheme.roseAccent) {
                VStack(spacing: 12) {
                    Text("「\(card.affirmation)」")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                        .multilineTextAlignment(.center)
                        .lineSpacing(5)

                    FlowKeywordRow(keywords: card.keywords, isAngel: true)
                }
                .frame(maxWidth: .infinity)
            }

            // 給今日苦惱的溫柔建議
            MysticalCardContainer(borderColor: AppTheme.roseSoft.opacity(0.65)) {
                VStack(alignment: .leading, spacing: 10) {
                    Label("給今日苦惱的天使訊息", systemImage: "sparkles")
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.roseAccent)

                    Text(card.guidance)
                        .font(.system(size: 15))
                        .foregroundColor(AppTheme.textPrimary)
                        .lineSpacing(6)
                }
            }

            // 今日一個微行動
            MysticalCardContainer(
                borderColor: AppTheme.roseSoft.opacity(0.75),
                backgroundColor: AppTheme.roseTint.opacity(0.55)
            ) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("今天就能做的一個小行動", systemImage: "leaf")
                        .font(.system(size: 14.5, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.roseAccent)

                    Text(card.smallAction)
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundColor(AppTheme.espressoInk)
                        .lineSpacing(5)
                }
            }

            HStack(spacing: 10) {
                Button {
                    HapticManager.lightTap()
                    showShareSheet = true
                } label: {
                    Label("分享 IG 限動卡", systemImage: "square.and.arrow.up")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppTheme.roseAccent))
                }
                .buttonStyle(.plain)

                Button {
                    resetDraw()
                } label: {
                    Text("再抽一張")
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.espressoInk)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 13)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.roseSoft, lineWidth: 1))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
    }

    private func drawAngelCard() {
        HapticManager.mediumImpact()
        SoundEffectManager.shared.playShuffle()
        isDrawing = true
        let card = DeckRepository.shared.drawAngelCard(for: selectedMood)
        drawnAngel = card
        storage.saveAngelGuidance(mood: selectedMood, card: card)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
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

    private func resetDraw() {
        HapticManager.lightTap()
        withAnimation(.easeInOut(duration: 0.3)) {
            isFlipped = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            drawnAngel = nil
        }
    }
}
