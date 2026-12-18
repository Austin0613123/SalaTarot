import SwiftUI

struct QuestionReadingView: View {
    enum Step {
        case input
        case pickCards
        case result
    }

    @EnvironmentObject private var storage: ReadingStorage
    @EnvironmentObject private var profileStore: UserProfileStore

    @State private var step: Step = .input
    @State private var question: String = ""
    @State private var selectedSpread: SpreadType = .pastPresentFuture
    @State private var shuffledDeck: [TarotCard] = DeckRepository.shared.shuffledTarotDeck()
    @State private var selectedDeckIndices: [Int] = []
    @State private var isShuffling = false

    @State private var drawnCards: [DrawnTarotCard] = []
    @State private var flippedCardIDs: Set<UUID> = []
    @State private var synthesis: ReadingSynthesis?
    @State private var zoomedCard: DrawnTarotCard?
    @FocusState private var isQuestionFocused: Bool

    private let quickQuestions = [
        "你心想的事情，可以順利解決嗎？",
        "近期這段感情會有什麼發展？",
        "接下來三個月我的事業運勢如何？",
        "眼前的這個選擇，我應該勇敢踏出嗎？"
    ]

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .tarot)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    switch step {
                    case .input:
                        inputStageView
                    case .pickCards:
                        pickStageView
                    case .result:
                        resultStageView
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("問題占卜")
        .navigationBarTitleDisplayMode(.inline)
        .onTapGesture {
            isQuestionFocused = false
        }
        .sheet(item: $zoomedCard) { card in
            TarotCardZoomSheet(drawn: card)
        }
    }

    // MARK: - Stage 1: 輸入問題與選擇牌陣

    private var inputStageView: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("向 Sala 塔羅提問")
                    .font(.system(size: 23, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)
                Text("問題越具體清晰，牌面映照出的方向就越明確喔～")
                    .font(.system(size: 13.5))
                    .foregroundColor(AppTheme.textSecondary)
            }

            SalaWindowCard(title: "輸入你的問題", accentColor: AppTheme.lavenderAccent) {
                VStack(alignment: .leading, spacing: 12) {
                    ZStack(alignment: .topLeading) {
                        if question.isEmpty {
                            Text("例如：我應該接受這份新工作機會嗎？或我們最近的關係該如何突破？")
                                .font(.system(size: 14))
                                .foregroundColor(AppTheme.textSecondary.opacity(0.65))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 8)
                        }
                        TextEditor(text: $question)
                            .focused($isQuestionFocused)
                            .scrollContentBackground(.hidden)
                            .font(.system(size: 15))
                            .foregroundColor(AppTheme.textPrimary)
                            .frame(minHeight: 84, maxHeight: 126)
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.creamMid)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(AppTheme.espressoInk.opacity(0.18), lineWidth: 1)
                            )
                    )

                    Text("或點選常見靈感問題：")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppTheme.textSecondary)

                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(quickQuestions, id: \.self) { sample in
                            Button {
                                HapticManager.lightTap()
                                question = sample
                                isQuestionFocused = false
                            } label: {
                                HStack {
                                    Text(sample)
                                        .font(.system(size: 13))
                                        .foregroundColor(AppTheme.espressoInk)
                                    Spacer()
                                    Image(systemName: "arrow.up.left")
                                        .font(.system(size: 11))
                                        .foregroundColor(AppTheme.lavenderAccent)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(AppTheme.lavenderTint.opacity(0.55))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            // 選擇牌陣
            VStack(alignment: .leading, spacing: 11) {
                Text("選擇占卜牌陣")
                    .font(.system(size: 15.5, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)

                ForEach(SpreadType.allCases) { spread in
                    let isSelected = selectedSpread == spread
                    Button {
                        HapticManager.lightTap()
                        selectedSpread = spread
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 20))
                                .foregroundColor(isSelected ? AppTheme.lavenderAccent : AppTheme.subtleLine)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(spread.title)
                                    .font(.system(size: 15.5, weight: .bold, design: .serif))
                                    .foregroundColor(AppTheme.espressoInk)
                                Text(spread.subtitle)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(15)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isSelected ? AppTheme.lavenderTint.opacity(0.5) : Color.white)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(isSelected ? AppTheme.lavenderAccent : AppTheme.espressoInk.opacity(0.22), lineWidth: isSelected ? 1.5 : 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Button("開始洗牌並抽牌") {
                isQuestionFocused = false
                beginShufflingStage()
            }
            .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.lavenderAccent))
            .disabled(question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity(question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1.0)
            .padding(.top, 4)
        }
    }

    // MARK: - Stage 2: 洗牌與親手抽牌

    private var pickStageView: some View {
        VStack(spacing: 20) {
            SalaWindowCard(title: selectedSpread.title, accentColor: AppTheme.lavenderAccent) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("心中默念的問題")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(AppTheme.lavenderAccent)
                    Text(question)
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                }
            }

            // 牌陣位置預覽槽
            HStack(spacing: 12) {
                ForEach(selectedSpread.positions) { pos in
                    let isFilled = selectedDeckIndices.count > pos.id
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isFilled ? AppTheme.lavenderTint : Color.white.opacity(0.85))
                            .frame(height: 58)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(
                                        isFilled ? AppTheme.lavenderAccent : AppTheme.espressoInk.opacity(0.25),
                                        style: StrokeStyle(lineWidth: 1.2, dash: isFilled ? [] : [5, 4])
                                    )
                            )
                            .overlay(
                                Image(systemName: isFilled ? "sparkles" : "plus")
                                    .foregroundColor(isFilled ? AppTheme.lavenderAccent : AppTheme.textSecondary.opacity(0.6))
                            )
                        Text(pos.title)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(isFilled ? AppTheme.lavenderAccent : AppTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            CardFanPickerView(
                deckCount: shuffledDeck.count,
                maxSelection: selectedSpread.cardCount,
                selectedIndices: $selectedDeckIndices,
                isShuffling: isShuffling,
                onSelectionChanged: {}
            )

            HStack(spacing: 12) {
                Button {
                    triggerShuffleAnimation()
                } label: {
                    Label("重新洗牌", systemImage: "shuffle")
                        .font(.system(size: 14.5, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.espressoInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.white)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.espressoInk.opacity(0.28), lineWidth: 1))
                        )
                }

                Button("揭曉牌面") {
                    finalizeSelectionAndProceed()
                }
                .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.lavenderAccent))
                .disabled(selectedDeckIndices.count != selectedSpread.cardCount)
                .opacity(selectedDeckIndices.count == selectedSpread.cardCount ? 1.0 : 0.45)
            }
        }
    }

    // MARK: - Stage 3: 翻牌與離線結構化解讀

    private var allCardsFlipped: Bool {
        !drawnCards.isEmpty && flippedCardIDs.count == drawnCards.count
    }

    private var resultStageView: some View {
        VStack(spacing: 20) {
            SalaWindowCard(title: synthesis?.topic.rawValue ?? selectedSpread.title, accentColor: AppTheme.lavenderAccent) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(selectedSpread.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppTheme.textSecondary)
                    Text("「\(question)」")
                        .font(.system(size: 17, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                }
            }

            // 牌面展示區
            if drawnCards.count == 1, let single = drawnCards.first {
                VStack(spacing: 10) {
                    Text(single.positionTitle ?? "核心指引")
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.lavenderAccent)

                    Button {
                        if flippedCardIDs.contains(single.id) {
                            HapticManager.lightTap()
                            zoomedCard = single
                        } else {
                            flipCard(single.id)
                        }
                    } label: {
                        FlipCardView(isFlipped: flippedCardIDs.contains(single.id)) {
                            TarotCardBackView()
                        } front: {
                            TarotCardFaceView(card: single.card, isReversed: single.isReversed)
                        }
                        .frame(width: 200, height: 300)
                    }
                    .buttonStyle(.plain)

                    if flippedCardIDs.contains(single.id) {
                        Text("點擊牌面可放大欣賞插畫")
                            .font(.system(size: 11.5))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            } else {
                VStack(spacing: 8) {
                    HStack(spacing: 12) {
                        ForEach(drawnCards) { drawn in
                            VStack(spacing: 8) {
                                Text(drawn.positionTitle ?? "")
                                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppTheme.lavenderAccent)

                                Button {
                                    if flippedCardIDs.contains(drawn.id) {
                                        HapticManager.lightTap()
                                        zoomedCard = drawn
                                    } else {
                                        flipCard(drawn.id)
                                    }
                                } label: {
                                    FlipCardView(isFlipped: flippedCardIDs.contains(drawn.id)) {
                                        TarotCardBackView(compact: true)
                                    } front: {
                                        TarotCardFaceView(card: drawn.card, isReversed: drawn.isReversed, compact: true)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)

                                if flippedCardIDs.contains(drawn.id) {
                                    Text(drawn.orientationLabel)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(drawn.isReversed ? AppTheme.roseAccent : AppTheme.sageAccent)
                                } else {
                                    Text("點擊翻牌")
                                        .font(.system(size: 11))
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                            }
                        }
                    }
                    if allCardsFlipped {
                        Text("點擊任一張已翻開的牌面可放大欣賞插畫細節")
                            .font(.system(size: 11.5))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }

            if !allCardsFlipped {
                Button("一次翻開所有牌面") {
                    revealAllCards()
                }
                .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.lavenderAccent))
            }

            if allCardsFlipped, let synthesis {
                VStack(spacing: 16) {
                    // 綜合解讀總結
                    SalaWindowCard(title: "薩拉牌面總結", accentColor: AppTheme.lavenderAccent) {
                        VStack(alignment: .leading, spacing: 10) {
                            Label(synthesis.headline, systemImage: "sparkles")
                                .font(.system(size: 16, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.lavenderAccent)

                            Text(synthesis.overallSummary)
                                .font(.system(size: 15))
                                .foregroundColor(AppTheme.textPrimary)
                                .lineSpacing(6)

                            if !synthesis.energyInsight.isEmpty {
                                Text(synthesis.energyInsight)
                                    .font(.system(size: 13.5))
                                    .foregroundColor(AppTheme.textSecondary)
                                    .lineSpacing(5)
                                    .padding(11)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(AppTheme.lavenderTint.opacity(0.45))
                                    )
                            }

                            Divider().background(AppTheme.subtleLine)

                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "quote.opening")
                                    .foregroundColor(AppTheme.antiqueGold)
                                Text(synthesis.closingBlessing)
                                    .font(.system(size: 14, weight: .semibold, design: .serif))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .lineSpacing(4)
                            }
                        }
                    }

                    // 逐張牌陣解析
                    ForEach(synthesis.interpretations) { item in
                        MysticalCardContainer {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(item.positionTitle)
                                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill(AppTheme.lavenderAccent))

                                    Text("\(item.drawn.card.displayTitle) · \(item.drawn.orientationLabel)")
                                        .font(.system(size: 16, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)
                                    Spacer()
                                }

                                if !item.positionSubtitle.isEmpty {
                                    Text(item.positionSubtitle)
                                        .font(.system(size: 12))
                                        .foregroundColor(AppTheme.textSecondary)
                                }

                                FlowKeywordRow(keywords: item.drawn.activeMeaning.keywords)

                                Text(item.tailoredInsight)
                                    .font(.system(size: 14.5))
                                    .foregroundColor(AppTheme.textPrimary)
                                    .lineSpacing(5)

                                Text("建議：\(item.actionAdvice)")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(AppTheme.bronzeGold)
                                    .padding(.top, 2)
                            }
                        }
                    }

                    // 導引至 App 內預約 Sala 親自占卜（自動帶入剛問的問題與自抽牌面）
                    NavigationLink {
                        SalaConsultationView(
                            prefilledQuestion: question,
                            prefilledBackground: "剛才於 App 抽到的參考牌面：\(drawnCards.map { "\($0.positionTitle ?? "")：\($0.card.nameZH)（\($0.orientationLabel)）" }.joined(separator: "、"))"
                        )
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("想請店主 Sala 針對這個問題親自抽牌與語音解牌？")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(AppTheme.espressoInk)
                                Text("點此預約專屬親算（會自動帶入你的問題，無需重打）")
                                    .font(.system(size: 11.5))
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(AppTheme.roseAccent)
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(AppTheme.roseTint.opacity(0.65))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.roseSoft.opacity(0.55), lineWidth: 1))
                        )
                    }
                    .buttonStyle(.plain)

                    Button("占卜下一個問題") {
                        resetForNewQuestion()
                    }
                    .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.espressoInk))
                    .padding(.top, 4)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
    }

    // MARK: - Actions

    private func beginShufflingStage() {
        HapticManager.mediumImpact()
        selectedDeckIndices = []
        shuffledDeck = DeckRepository.shared.shuffledTarotDeck()
        withAnimation(.easeInOut(duration: 0.3)) {
            step = .pickCards
        }
        triggerShuffleAnimation()
    }

    private func triggerShuffleAnimation() {
        HapticManager.lightTap()
        SoundEffectManager.shared.playShuffle()
        selectedDeckIndices = []
        isShuffling = true
        shuffledDeck = DeckRepository.shared.shuffledTarotDeck()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            isShuffling = false
        }
    }

    private func finalizeSelectionAndProceed() {
        HapticManager.mediumImpact()
        let cards = DeckRepository.shared.drawTarotCards(
            from: selectedDeckIndices,
            in: shuffledDeck,
            spread: selectedSpread
        )
        let result = TarotReadingEngine.shared.synthesize(
            question: question,
            spread: selectedSpread,
            drawnCards: cards,
            natalChart: profileStore.natalChart
        )
        drawnCards = cards
        synthesis = result
        flippedCardIDs = []

        storage.saveQuestionReading(
            question: question,
            spread: selectedSpread,
            drawnCards: cards,
            summaryText: result.overallSummary
        )

        withAnimation(.easeInOut(duration: 0.32)) {
            step = .result
        }
    }

    private func flipCard(_ id: UUID) {
        guard !flippedCardIDs.contains(id) else { return }
        HapticManager.cardFlip()
        SoundEffectManager.shared.playChime()
        withAnimation(.spring(response: 0.72, dampingFraction: 0.78)) {
            _ = flippedCardIDs.insert(id)
        }
        if flippedCardIDs.count == drawnCards.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                HapticManager.success()
            }
        }
    }

    private func revealAllCards() {
        for (idx, card) in drawnCards.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.22) {
                flipCard(card.id)
            }
        }
    }

    private func resetForNewQuestion() {
        HapticManager.lightTap()
        question = ""
        selectedDeckIndices = []
        drawnCards = []
        flippedCardIDs = []
        synthesis = nil
        withAnimation(.easeInOut(duration: 0.25)) {
            step = .input
        }
    }
}
