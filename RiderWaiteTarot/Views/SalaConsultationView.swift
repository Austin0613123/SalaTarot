import SwiftUI

/// 預約店主 Sala 親自抽牌與解答（Apple StoreKit 2 消耗型內購 + 火漆信封拆封儀式）
struct SalaConsultationView: View {
    var prefilledQuestion: String = ""
    var prefilledBackground: String = ""

    @EnvironmentObject private var profileStore: UserProfileStore
    @StateObject private var storeKit = StoreKitManager.shared
    @StateObject private var inbox = SalaInboxBadgeStore.shared

    @State private var selectedPlan: ConsultationPlan = .singleReading
    @State private var questionText: String = ""
    @State private var backgroundNote: String = ""
    @State private var didApplyPrefill = false

    @State private var isSubmitting = false
    @State private var errorMessage: String?
    @State private var successBanner: String?

    @State private var orders: [ConsultationOrder] = []
    @State private var isLoadingOrders = false
    @State private var selectedOrder: ConsultationOrder?
    @State private var showAuthModal = false
    @FocusState private var focusedField: Field?

    private enum Field { case question, background }

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .tarot)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    introBanner
                    planSelectorSection
                    questionInputSection
                    purchaseButtonSection
                    myOrdersSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("Sala 親自占卜")
        .navigationBarTitleDisplayMode(.inline)
        .onTapGesture { focusedField = nil }
        .onAppear {
            if !didApplyPrefill {
                didApplyPrefill = true
                if !prefilledQuestion.isEmpty && questionText.isEmpty {
                    questionText = prefilledQuestion
                }
                if !prefilledBackground.isEmpty && backgroundNote.isEmpty {
                    backgroundNote = prefilledBackground
                }
            }
        }
        .task {
            await storeKit.loadProducts()
            await fetchOrders()
        }
        .onChange(of: profileStore.isSignedIn) { _, signedIn in
            if signedIn {
                Task { await fetchOrders() }
            }
        }
        .sheet(item: $selectedOrder) { order in
            ConsultationDetailSheet(order: order)
        }
        .sheet(isPresented: $showAuthModal) {
            WelcomeLoginView(
                isModal: true,
                modalSubtitle: "預約 Sala 親算前請先登入或註冊會員，方便接收專屬解牌與語音",
                initialMode: .register
            )
            .environmentObject(profileStore)
        }
    }

    // MARK: - 頂部說明與信任背書

    private var introBanner: some View {
        SalaWindowCard(title: "@sala_tarot · 店主親算服務", accentColor: AppTheme.roseAccent) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    SalaSunEyeEmblem(size: 42, color: AppTheme.bronzeGold)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("由店主 Sala 親自為你抽牌解讀")
                            .font(.system(size: 16.5, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        Text("結合你的本命星盤＋實體韋特抽牌・24–48 小時內送達火漆回信")
                            .font(.system(size: 11.5))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Spacer()
                }

                // 交付內容亮點條
                HStack(spacing: 8) {
                    deliverableChip(icon: "rectangle.stack", text: "呈現實抽牌面")
                    deliverableChip(icon: "waveform", text: "文字／語音解答")
                    deliverableChip(icon: "camera", text: "可附桌牌實拍")
                }
            }
        }
    }

    private func deliverableChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10.5))
                .foregroundColor(AppTheme.roseAccent)
            Text(text)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(AppTheme.espressoInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(AppTheme.roseTint.opacity(0.65)))
    }

    // MARK: - 方案選擇（含明確交付差異說明）

    private var planSelectorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("1. 選擇親算方案")
                .font(.system(size: 15, weight: .bold, design: .serif))
                .foregroundColor(AppTheme.espressoInk)

            ForEach(ConsultationPlan.allCases) { plan in
                let isSelected = selectedPlan == plan
                Button {
                    HapticManager.lightTap()
                    selectedPlan = plan
                } label: {
                    VStack(alignment: .leading, spacing: 7) {
                        HStack {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 19))
                                .foregroundColor(isSelected ? AppTheme.roseAccent : AppTheme.subtleLine)

                            Text(plan.title)
                                .font(.system(size: 15.5, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.espressoInk)

                            Spacer()

                            Text(storeKit.displayPrice(for: plan))
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundColor(AppTheme.roseAccent)
                        }

                        Text(plan.highlightTag)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(plan == .spreadReading ? .white : AppTheme.roseAccent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(plan == .spreadReading ? AppTheme.roseAccent : AppTheme.roseTint))
                            .padding(.leading, 27)

                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(deliverables(for: plan), id: \.self) { line in
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(AppTheme.sageAccent)
                                    Text(line)
                                        .font(.system(size: 12.2))
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                            }
                        }
                        .padding(.leading, 27)
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(isSelected ? AppTheme.roseTint.opacity(0.45) : Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? AppTheme.roseAccent : AppTheme.espressoInk.opacity(0.22),
                                        lineWidth: isSelected ? 1.6 : 1
                                    )
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func deliverables(for plan: ConsultationPlan) -> [String] {
        switch plan {
        case .singleReading:
            return [
                "針對單一具體問題・Sala 親抽 1 張韋特牌",
                "於 App 完整展示實抽正逆位牌面",
                "附上精準文字重點解析與行動建議"
            ]
        case .spreadReading:
            return [
                "複雜感情／事業／重要抉擇・親抽三張深度牌陣",
                "結合你的本命太陽／月亮／上升星盤脈絡解牌",
                "完整長文解析 ＋ 可附 Sala 親錄語音與桌牌實拍照"
            ]
        }
    }

    // MARK: - 問題與補充背景

    private var questionInputSection: some View {
        SalaWindowCard(title: "2. 留下你想問 Sala 的問題", accentColor: AppTheme.espressoInk) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("核心提問")
                        .font(.system(size: 13.5, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)

                    ZStack(alignment: .topLeading) {
                        if questionText.isEmpty {
                            Text("例如：我們目前曖昧三個月了，接下來三個月他對這段關係的想法與發展方向？")
                                .font(.system(size: 13.5))
                                .foregroundColor(AppTheme.textSecondary.opacity(0.65))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 8)
                        }
                        TextEditor(text: $questionText)
                            .focused($focusedField, equals: .question)
                            .scrollContentBackground(.hidden)
                            .font(.system(size: 14.5))
                            .foregroundColor(AppTheme.espressoInk)
                            .frame(minHeight: 82, maxHeight: 130)
                    }
                    .padding(10)
                    .background(inputBox)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("背景補充（可選）")
                        .font(.system(size: 13.5, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)

                    ZStack(alignment: .topLeading) {
                        if backgroundNote.isEmpty {
                            Text("可簡短補充你們的認識經過、目前卡住的地方，幫助 Sala 抓得更準...")
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.textSecondary.opacity(0.65))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 8)
                        }
                        TextEditor(text: $backgroundNote)
                            .focused($focusedField, equals: .background)
                            .scrollContentBackground(.hidden)
                            .font(.system(size: 14))
                            .foregroundColor(AppTheme.espressoInk)
                            .frame(minHeight: 62, maxHeight: 110)
                    }
                    .padding(10)
                    .background(inputBox)
                }
            }
        }
    }

    private var inputBox: some View {
        RoundedRectangle(cornerRadius: 13, style: .continuous)
            .fill(AppTheme.creamMid)
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(AppTheme.espressoInk.opacity(0.18), lineWidth: 1)
            )
    }

    // MARK: - 付款送出按鈕

    private var purchaseButtonSection: some View {
        VStack(spacing: 10) {
            if let errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(AppTheme.roseAccent)
                    Text(errorMessage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppTheme.roseAccent)
                    Spacer()
                }
                .padding(11)
                .background(RoundedRectangle(cornerRadius: 11).fill(AppTheme.roseTint.opacity(0.75)))
            }

            if let successBanner {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(AppTheme.sageAccent)
                    Text(successBanner)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(AppTheme.sageAccent)
                    Spacer()
                }
                .padding(11)
                .background(RoundedRectangle(cornerRadius: 11).fill(AppTheme.sageTint.opacity(0.8)))
            }

            Button {
                focusedField = nil
                if !profileStore.isSignedIn {
                    showAuthModal = true
                } else {
                    Task { await purchaseAndSubmit() }
                }
            } label: {
                if isSubmitting {
                    ProgressView().tint(.white)
                } else {
                    Text(profileStore.isSignedIn
                         ? "預約 Sala 為我親算 · \(storeKit.displayPrice(for: selectedPlan))"
                         : "登入會員並預約 Sala 親算")
                }
            }
            .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.roseAccent))
            .disabled(isSubmitting || questionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .opacity((isSubmitting || questionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) ? 0.45 : 1.0)

            Text("透過 Apple App Store 安全付款；Sala 解答完成後會在主頁亮起紅點提醒，點擊即可拆封信件。")
                .font(.system(size: 11.5))
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - 我的預約與 Sala 回覆列表

    private var myOrdersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("我的親算信箱")
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)
                Spacer()
                Button {
                    Task { await fetchOrders() }
                } label: {
                    Label("重新整理", systemImage: "arrow.clockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(AppTheme.bronzeGold)
                }
            }

            if !profileStore.isSignedIn {
                MysticalCardContainer {
                    Text("登入 Sala 會員帳號後，即可在此永久保存與查看 Sala 的所有親算牌面與語音回覆。")
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                }
            } else if isLoadingOrders {
                ProgressView("載入中...")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            } else if orders.isEmpty {
                MysticalCardContainer {
                    Text("目前還沒有親算紀錄。留下你想深入釐清的問題，讓 Sala 親自為你抽牌解答吧。")
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                }
            } else {
                ForEach(orders) { order in
                    let isUnread = order.isAnswered && !inbox.isConsultationOpened(order.id)
                    Button {
                        HapticManager.lightTap()
                        selectedOrder = order
                    } label: {
                        MysticalCardContainer(borderColor: order.isAnswered ? AppTheme.sageAccent.opacity(0.55) : AppTheme.roseSoft.opacity(0.5)) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(order.isAnswered
                                         ? (isUnread ? "Sala 寄來回信囉 · 點擊拆封" : "Sala 已解答 · 點擊重溫")
                                         : "等待 Sala 親抽中")
                                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                        .foregroundColor(order.isAnswered ? (isUnread ? .white : AppTheme.sageAccent) : AppTheme.roseAccent)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 3.5)
                                        .background(Capsule().fill(order.isAnswered ? (isUnread ? AppTheme.roseAccent : AppTheme.sageTint) : AppTheme.roseTint))

                                    Spacer()

                                    Text(order.formattedCreatedDate)
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundColor(AppTheme.textSecondary)
                                }

                                Text(order.question)
                                    .font(.system(size: 14.5, weight: .bold, design: .serif))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .lineLimit(2)

                                HStack(spacing: 10) {
                                    Text("\(order.planTitle) · \(order.priceDisplay)")
                                        .font(.system(size: 12))
                                        .foregroundColor(AppTheme.textSecondary)
                                    if order.audioURL != nil {
                                        Label("含語音", systemImage: "waveform")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(AppTheme.lavenderAccent)
                                    }
                                    if !order.drawnCards.isEmpty {
                                        Label("\(order.drawnCards.count) 張實抽牌", systemImage: "rectangle.stack")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(AppTheme.bronzeGold)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11))
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Actions

    private func fetchOrders() async {
        guard let token = profileStore.authToken, !token.isEmpty else { return }
        isLoadingOrders = true
        defer { isLoadingOrders = false }
        if let fetched = try? await ConsultationAPI.shared.fetchConsultations(token: token) {
            orders = fetched
        }
        await inbox.refresh(token: token)
    }

    private func purchaseAndSubmit() async {
        guard let token = profileStore.authToken, !token.isEmpty else {
            showAuthModal = true
            return
        }
        errorMessage = nil
        successBanner = nil
        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let purchase = try await storeKit.purchase(plan: selectedPlan)
            let created = try await ConsultationAPI.shared.createConsultation(
                token: token,
                transactionId: purchase.transactionId,
                plan: selectedPlan,
                priceDisplay: purchase.displayPrice,
                question: questionText.trimmingCharacters(in: .whitespacesAndNewlines),
                backgroundNote: backgroundNote.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            await purchase.finish()

            HapticManager.success()
            SoundEffectManager.shared.playChime()
            questionText = ""
            backgroundNote = ""
            successBanner = "已收到你的專屬預約（#\(created.id)）！Sala 會在親自抽牌後送上解答。"
            await fetchOrders()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - 訂單詳情頁（含「火漆信封」首次拆封儀式、實抽牌面翻牌與放大、語音與實拍照）

private struct ConsultationDetailSheet: View {
    let order: ConsultationOrder
    @Environment(\.dismiss) private var dismiss
    @StateObject private var inbox = SalaInboxBadgeStore.shared

    @State private var isEnvelopeOpened = false
    @State private var flippedIndices: Set<Int> = []
    @State private var zoomedCard: DrawnTarotCard?
    @State private var showPhotoZoom = false

    var body: some View {
        NavigationStack {
            ZStack {
                StarfieldBackgroundView(mode: .tarot)

                if order.isAnswered && !isEnvelopeOpened {
                    waxSealEnvelopeView
                } else {
                    detailScrollContent
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                }
            }
            .navigationTitle("Sala 專屬解牌")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .foregroundColor(AppTheme.espressoInk)
                }
            }
            .onAppear {
                if !order.isAnswered || inbox.isConsultationOpened(order.id) {
                    isEnvelopeOpened = true
                    flippedIndices = Set(order.drawnCards.indices)
                }
            }
            .sheet(item: $zoomedCard) { card in
                TarotCardZoomSheet(drawn: card)
            }
            .sheet(isPresented: $showPhotoZoom) {
                if let url = order.photoURL {
                    RemotePhotoZoomSheet(url: url, title: "Sala 實拍桌牌照")
                }
            }
        }
    }

    /// 首次收到回覆時的火漆封緘信封拆封儀式
    private var waxSealEnvelopeView: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 18) {
                Text("一封來自 Sala 的專屬回信")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(AppTheme.bronzeGold)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(AppTheme.warmYellowTint))

                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color(hex: "#FFFDF8"))
                        .frame(width: 286, height: 196)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(AppTheme.espressoInk.opacity(0.28), lineWidth: 1.3)
                        )
                        .shadow(color: AppTheme.espressoInk.opacity(0.12), radius: 20, y: 12)

                    // 信封摺痕線
                    Path { p in
                        p.move(to: CGPoint(x: 12, y: 14))
                        p.addLine(to: CGPoint(x: 143, y: 108))
                        p.addLine(to: CGPoint(x: 274, y: 14))
                    }
                    .stroke(AppTheme.espressoInk.opacity(0.18), lineWidth: 1.1)
                    .frame(width: 286, height: 196)

                    // 豆沙玫瑰火漆印章
                    Button {
                        openWaxSeal()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(AppTheme.roseAccent)
                                .frame(width: 68, height: 68)
                                .shadow(color: AppTheme.roseAccent.opacity(0.45), radius: 12, y: 5)
                            Circle()
                                .strokeBorder(Color.white.opacity(0.45), lineWidth: 1.5)
                                .frame(width: 56, height: 56)
                            SalaSunEyeEmblem(size: 30, color: Color(hex: "#FFF9F0"))
                        }
                    }
                    .buttonStyle(.plain)
                    .offset(y: 6)
                }

                VStack(spacing: 6) {
                    Text("「\(order.question)」")
                        .font(.system(size: 16, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 26)

                    Text("Sala 已親自為你抽出 \(order.drawnCards.count) 張韋特塔羅牌")
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }

            Button("輕觸火漆印章・拆開回信") {
                openWaxSeal()
            }
            .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.roseAccent))
            .padding(.horizontal, 36)

            Spacer()
        }
    }

    private func openWaxSeal() {
        HapticManager.mediumImpact()
        SoundEffectManager.shared.playWaxSeal()
        inbox.markConsultationOpened(order.id)
        withAnimation(.spring(response: 0.55, dampingFraction: 0.8)) {
            isEnvelopeOpened = true
        }
        // 拆封後逐張自動優雅翻開 Sala 親抽牌面
        for idx in order.drawnCards.indices {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.38 + Double(idx) * 0.28) {
                HapticManager.cardFlip()
                SoundEffectManager.shared.playChime()
                withAnimation(.spring(response: 0.68, dampingFraction: 0.78)) {
                    _ = flippedIndices.insert(idx)
                }
            }
        }
    }

    private var detailScrollContent: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                SalaWindowCard(title: "\(order.planTitle) · \(order.priceDisplay)", accentColor: AppTheme.roseAccent) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("你的提問")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(AppTheme.roseAccent)
                        Text(order.question)
                            .font(.system(size: 16, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        if !order.backgroundNote.isEmpty {
                            Text("背景補充：\(order.backgroundNote)")
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.textSecondary)
                                .padding(.top, 2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if order.isAnswered {
                    if !order.drawnCards.isEmpty {
                        SalaWindowCard(title: "Sala 實際為你抽出的牌", accentColor: AppTheme.bronzeGold) {
                            VStack(spacing: 10) {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 14) {
                                        ForEach(Array(order.drawnCards.enumerated()), id: \.offset) { idx, item in
                                            if let tarot = DeckRepository.shared.card(byId: item.cardId) {
                                                let drawn = DrawnTarotCard(
                                                    card: tarot,
                                                    isReversed: item.isReversed,
                                                    positionTitle: item.positionTitle
                                                )
                                                VStack(spacing: 6) {
                                                    Text(item.positionTitle)
                                                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                                        .foregroundColor(AppTheme.lavenderAccent)

                                                    Button {
                                                        if flippedIndices.contains(idx) {
                                                            HapticManager.lightTap()
                                                            zoomedCard = drawn
                                                        } else {
                                                            HapticManager.cardFlip()
                                                            SoundEffectManager.shared.playChime()
                                                            withAnimation(.spring(response: 0.68, dampingFraction: 0.78)) {
                                                                _ = flippedIndices.insert(idx)
                                                            }
                                                        }
                                                    } label: {
                                                        FlipCardView(isFlipped: flippedIndices.contains(idx)) {
                                                            TarotCardBackView(compact: true)
                                                        } front: {
                                                            TarotCardFaceView(card: tarot, isReversed: item.isReversed, compact: true)
                                                        }
                                                        .frame(width: 116, height: 174)
                                                    }
                                                    .buttonStyle(.plain)

                                                    Text("\(tarot.nameZH)（\(item.isReversed ? "逆位" : "正位")）")
                                                        .font(.system(size: 12.5, weight: .bold, design: .serif))
                                                        .foregroundColor(AppTheme.espressoInk)
                                                }
                                            }
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                                Text("點擊任一張牌面可放大檢視細節")
                                    .font(.system(size: 11.5))
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                        }
                    }

                    if let photoURL = order.photoURL {
                        MysticalCardContainer(borderColor: AppTheme.antiqueGold.opacity(0.4)) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Label("實際桌牌實拍照", systemImage: "camera")
                                        .font(.system(size: 13.5, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)
                                    Spacer()
                                    Text("點擊放大")
                                        .font(.system(size: 11.5))
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                                Button {
                                    showPhotoZoom = true
                                } label: {
                                    AsyncImage(url: photoURL) { phase in
                                        switch phase {
                                        case .success(let image):
                                            image.resizable()
                                                .scaledToFill()
                                                .frame(maxHeight: 240)
                                                .clipped()
                                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        case .failure:
                                            Text("實拍照暫時無法顯示")
                                                .font(.system(size: 13))
                                                .foregroundColor(AppTheme.textSecondary)
                                        default:
                                            ProgressView().frame(maxWidth: .infinity, minHeight: 140)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if let audioURL = order.audioURL {
                        VoicePlayerView(url: audioURL)
                    }

                    if !order.salaReply.isEmpty {
                        SalaWindowCard(title: "Sala 的專屬解讀", accentColor: AppTheme.sageAccent) {
                            Text(order.salaReply)
                                .font(.system(size: 15))
                                .foregroundColor(AppTheme.espressoInk)
                                .lineSpacing(6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                } else {
                    MysticalCardContainer {
                        VStack(spacing: 10) {
                            SalaSunEyeEmblem(size: 42, color: AppTheme.bronzeGold)
                            Text("Sala 正在靜心為你安排抽牌")
                                .font(.system(size: 16, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.espressoInk)
                            Text("完成後會在此呈現實際抽出的塔羅牌面、文字解讀與語音回覆，請稍候再回來拆封信件。")
                                .font(.system(size: 13.5))
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .lineSpacing(4)
                        }
                        .padding(.vertical, 10)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
    }
}
