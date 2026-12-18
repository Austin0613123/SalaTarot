import SwiftUI

/// Sala 每月固定一次「許願點蠟燭儀式」課金預約與燭光回信頁
struct SalaCandleView: View {
    @EnvironmentObject private var profileStore: UserProfileStore
    @StateObject private var storeKit = StoreKitManager.shared
    @StateObject private var inbox = SalaInboxBadgeStore.shared

    @State private var settings: CandleSettings?
    @State private var selectedPlan: CandlePlan = .single
    @State private var selectedTheme: CandleTheme = .love
    @State private var customThemeText: String = ""
    @State private var wishText: String = ""

    @State private var isSubmitting = false
    @State private var isRestoring = false
    @State private var errorMessage: String?
    @State private var successBanner: String?

    @State private var orders: [CandleOrder] = []
    @State private var isLoadingOrders = false
    @State private var selectedOrder: CandleOrder?
    @State private var showAuthModal = false
    @FocusState private var focusedField: Field?

    private enum Field { case customTheme, wish }

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .tarot)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    ritualScheduleBanner
                    planSelectorSection
                    themeAndWishSection
                    submitSection
                    myCandlesSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("每月許願點蠟燭")
        .navigationBarTitleDisplayMode(.inline)
        .onTapGesture { focusedField = nil }
        .task {
            await storeKit.loadProducts()
            await loadAll()
        }
        .onChange(of: profileStore.isSignedIn) { _, signedIn in
            if signedIn {
                Task { await loadAll() }
            }
        }
        .sheet(item: $selectedOrder) { order in
            CandleDetailSheet(order: order)
        }
        .sheet(isPresented: $showAuthModal) {
            WelcomeLoginView(
                isModal: true,
                modalSubtitle: "預約點蠟燭前請先登入或註冊 Sala 會員，方便收到專屬燭火照與祝福",
                initialMode: .register
            )
            .environmentObject(profileStore)
        }
    }

    private var ritualScheduleBanner: some View {
        SalaWindowCard(title: "每月固定一次 · Sala 能量儀式", accentColor: AppTheme.bronzeGold) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.warmYellowTint)
                            .frame(width: 48, height: 48)
                        Image(systemName: "flame.fill")
                            .font(.system(size: 22))
                            .foregroundColor(AppTheme.bronzeGold)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(settings?.ritualTitle ?? "Sala 每月固定許願點蠟燭儀式")
                            .font(.system(size: 16.5, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        Text("本期固定點燭日：\(settings?.nextRitualDate ?? "每月 25 日 21:00")")
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.bronzeGold)
                    }
                    Spacer()
                }

                Text(settings?.ritualNote ?? "每個月固定由 Sala 親手為預約名單點燃對應主題的許願蠟燭，點燃後將在 App 內送上實拍燭火照與燭況能量祝福。")
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .lineSpacing(4)

                HStack(spacing: 14) {
                    Label("點燃實拍燭火照", systemImage: "camera")
                    Label("燭光能量解讀", systemImage: "sparkles")
                    Label("專屬許願留存", systemImage: "bookmark")
                }
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(AppTheme.espressoInk.opacity(0.85))
                .padding(.top, 2)
            }
        }
    }

    private var planSelectorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("1. 選擇預約方案")
                .font(.system(size: 15, weight: .bold, design: .serif))
                .foregroundColor(AppTheme.espressoInk)

            ForEach(CandlePlan.allCases) { plan in
                let isSelected = selectedPlan == plan
                Button {
                    HapticManager.lightTap()
                    selectedPlan = plan
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 19))
                                .foregroundColor(isSelected ? AppTheme.bronzeGold : AppTheme.subtleLine)

                            Text(plan.title)
                                .font(.system(size: 15.5, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.espressoInk)

                            Spacer()

                            Text(storeKit.displayPrice(for: plan))
                                .font(.system(size: 15.5, weight: .bold, design: .rounded))
                                .foregroundColor(AppTheme.bronzeGold)
                        }

                        Text(plan.highlightTag)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(plan == .monthly ? .white : AppTheme.bronzeGold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(plan == .monthly ? AppTheme.bronzeGold : AppTheme.warmYellowTint))
                            .padding(.leading, 27)

                        Text(plan.summary)
                            .font(.system(size: 12.5))
                            .foregroundColor(AppTheme.textSecondary)
                            .lineSpacing(3)
                            .padding(.leading, 27)
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(isSelected ? AppTheme.warmYellowTint.opacity(0.55) : Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? AppTheme.bronzeGold : AppTheme.espressoInk.opacity(0.22),
                                        lineWidth: isSelected ? 1.6 : 1
                                    )
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var themeAndWishSection: some View {
        SalaWindowCard(title: "2. 選擇蠟燭主題與本月願望", accentColor: AppTheme.bronzeGold) {
            VStack(alignment: .leading, spacing: 14) {
                Text("許願主題（可選預設或自訂其他）")
                    .font(.system(size: 13.5, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(CandleTheme.allCases) { item in
                        let selected = selectedTheme == item
                        Button {
                            HapticManager.lightTap()
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedTheme = item
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: item.icon)
                                    .font(.system(size: 11.5))
                                Text(item.rawValue)
                                    .font(.system(size: 12.5, weight: selected ? .bold : .medium, design: .rounded))
                            }
                            .foregroundColor(selected ? .white : AppTheme.espressoInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(selected ? AppTheme.bronzeGold : AppTheme.creamMid)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                if selectedTheme == .other {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("自訂許願主題")
                            .font(.system(size: 13, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.bronzeGold)
                        TextField("例如：搬家順利、寵物平安、創意靈感爆發...", text: $customThemeText)
                            .focused($focusedField, equals: .customTheme)
                            .font(.system(size: 14.5))
                            .padding(11)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(AppTheme.creamMid)
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.bronzeGold.opacity(0.45), lineWidth: 1))
                            )
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("寫下你的本月願望")
                        .font(.system(size: 13.5, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)

                    ZStack(alignment: .topLeading) {
                        if wishText.isEmpty {
                            Text("用正向、具體的方式寫下你這個月最想實現的心願，Sala 點燭時會替你一同誠心祝禱...")
                                .font(.system(size: 13.5))
                                .foregroundColor(AppTheme.textSecondary.opacity(0.65))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 8)
                        }
                        TextEditor(text: $wishText)
                            .focused($focusedField, equals: .wish)
                            .scrollContentBackground(.hidden)
                            .font(.system(size: 14.5))
                            .foregroundColor(AppTheme.espressoInk)
                            .frame(minHeight: 88, maxHeight: 130)
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(AppTheme.creamMid)
                            .overlay(RoundedRectangle(cornerRadius: 13).stroke(AppTheme.espressoInk.opacity(0.18), lineWidth: 1))
                    )
                }
            }
        }
    }

    private var submitSection: some View {
        VStack(spacing: 10) {
            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(AppTheme.roseAccent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(11)
                    .background(RoundedRectangle(cornerRadius: 11).fill(AppTheme.roseTint.opacity(0.75)))
            }

            if let successBanner {
                Text(successBanner)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppTheme.sageAccent)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
                         ? "預約點亮本月蠟燭 · \(storeKit.displayPrice(for: selectedPlan))"
                         : "登入會員並預約本月點蠟燭")
                }
            }
            .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.bronzeGold))
            .disabled(isSubmitting || !canSubmitWish)
            .opacity((isSubmitting || !canSubmitWish) ? 0.45 : 1.0)

            Text(selectedPlan == .monthly
                 ? "「每月點蠟燭守護訂閱」為每月自動續訂方案（週期 1 個月，價格 \(storeKit.displayPrice(for: .monthly))）。確認購買後將由您的 Apple 帳號扣款；除非於當期結束前至少 24 小時關閉自動續訂，否則將自動續期並於到期前 24 小時內扣款。可隨時前往 iPhone「設定 → Apple 帳號 → 訂閱項目」管理或取消。"
                 : "透過 Apple App Store 安全付款，固定儀式日點燃後即可在下方查看實拍燭火與祝福。")
                .font(.system(size: 11.5))
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            HStack(spacing: 14) {
                Button {
                    Task { await restorePurchasesAction() }
                } label: {
                    if isRestoring {
                        ProgressView()
                            .scaleEffect(0.75)
                    } else {
                        Text("恢復購買")
                    }
                }
                .disabled(isRestoring)

                Text("·").foregroundColor(AppTheme.textSecondary.opacity(0.6))
                Link("隱私權政策", destination: SalaAuthAPI.shared.privacyPolicyURL)
                Text("·").foregroundColor(AppTheme.textSecondary.opacity(0.6))
                Link("使用條款", destination: SalaAuthAPI.shared.termsOfUseURL)
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(AppTheme.bronzeGold)
            .padding(.top, 2)
        }
    }

    private func restorePurchasesAction() async {
        isRestoring = true
        errorMessage = nil
        successBanner = nil
        defer { isRestoring = false }

        do {
            let hasActive = try await storeKit.restorePurchases()
            HapticManager.success()
            if hasActive {
                successBanner = "已成功恢復您的「每月點蠟燭守護訂閱」資格。"
            } else {
                successBanner = "已向 App Store 完成同步，目前查無有效中的月費訂閱。"
            }
        } catch {
            errorMessage = "恢復購買失敗：\(error.localizedDescription)"
        }
    }

    private var myCandlesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("我的點蠟燭許願紀錄")
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)
                Spacer()
                Button {
                    Task { await loadAll() }
                } label: {
                    Label("重新整理", systemImage: "arrow.clockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(AppTheme.bronzeGold)
                }
            }

            if !profileStore.isSignedIn {
                MysticalCardContainer {
                    Text("登入 Sala 會員後，你預約過的每期許願蠟燭與 Sala 實拍燭火回信都會永久保存在這裡。")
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
                    Text("還沒有點蠟燭預約紀錄，寫下這個月的心願讓 Sala 替你點亮燭光吧。")
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                }
            } else {
                ForEach(orders) { order in
                    let isUnread = order.isLit && !inbox.isCandleOpened(order.id)
                    Button {
                        HapticManager.lightTap()
                        if order.isLit {
                            inbox.markCandleOpened(order.id)
                        }
                        selectedOrder = order
                    } label: {
                        MysticalCardContainer(borderColor: order.isLit ? AppTheme.bronzeGold.opacity(0.55) : AppTheme.espressoInk.opacity(0.18)) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(order.isLit ? "已點燃 · 點擊看燭光回信" : "已排入 \(order.ritualDate)")
                                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                        .foregroundColor(order.isLit ? AppTheme.bronzeGold : AppTheme.textSecondary)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(order.isLit ? AppTheme.warmYellowTint : AppTheme.creamMid))

                                    if isUnread {
                                        Circle().fill(AppTheme.roseAccent).frame(width: 8, height: 8)
                                    }

                                    Spacer()

                                    Text(order.displayTheme)
                                        .font(.system(size: 11.5, weight: .semibold))
                                        .foregroundColor(AppTheme.espressoInk)
                                }

                                Text(order.wishText)
                                    .font(.system(size: 14, weight: .semibold, design: .serif))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .lineLimit(2)

                                HStack {
                                    Text("\(order.planTitle) · \(order.priceDisplay)")
                                        .font(.system(size: 11.5))
                                        .foregroundColor(AppTheme.textSecondary)
                                    Spacer()
                                    Text(order.formattedCreatedDate)
                                        .font(.system(size: 11.5, design: .monospaced))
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

    private var canSubmitWish: Bool {
        let hasWish = !wishText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if selectedTheme == .other {
            return hasWish && !customThemeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return hasWish
    }

    private func loadAll() async {
        if let fetchedSettings = try? await CandleAPI.shared.fetchSettings() {
            settings = fetchedSettings
        }
        guard let token = profileStore.authToken, !token.isEmpty else { return }
        isLoadingOrders = true
        defer { isLoadingOrders = false }
        if let fetched = try? await CandleAPI.shared.fetchMyCandles(token: token) {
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
            let purchase = try await storeKit.purchase(candlePlan: selectedPlan)
            let created = try await CandleAPI.shared.createCandleOrder(
                token: token,
                transactionId: purchase.transactionId,
                plan: selectedPlan,
                priceDisplay: purchase.displayPrice,
                theme: selectedTheme.rawValue,
                customTheme: selectedTheme == .other ? customThemeText.trimmingCharacters(in: .whitespacesAndNewlines) : "",
                wishText: wishText.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            await purchase.finish()

            HapticManager.success()
            SoundEffectManager.shared.playChime()
            wishText = ""
            customThemeText = ""
            successBanner = "已收到你的本月心願（#\(created.id)）！Sala 將於 \(created.ritualDate) 為你親手點燃蠟燭。"
            await loadAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct CandleDetailSheet: View {
    let order: CandleOrder
    @Environment(\.dismiss) private var dismiss
    @State private var showPhotoZoom = false

    var body: some View {
        NavigationStack {
            ZStack {
                StarfieldBackgroundView(mode: .tarot)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        SalaWindowCard(title: "許願蠟燭 · \(order.displayTheme)", accentColor: AppTheme.bronzeGold) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(order.planTitle)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(AppTheme.bronzeGold)
                                    Spacer()
                                    Text("場次：\(order.ritualDate)")
                                        .font(.system(size: 12))
                                        .foregroundColor(AppTheme.textSecondary)
                                }
                                Text(order.wishText)
                                    .font(.system(size: 15.5, weight: .bold, design: .serif))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .lineSpacing(4)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if order.isLit {
                            if let photoURL = order.photoURL {
                                MysticalCardContainer(borderColor: AppTheme.bronzeGold.opacity(0.4)) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack {
                                            Label("Sala 實拍點燃燭火", systemImage: "flame.fill")
                                                .font(.system(size: 14, weight: .bold, design: .serif))
                                                .foregroundColor(AppTheme.bronzeGold)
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
                                                        .frame(maxHeight: 260)
                                                        .clipped()
                                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                                case .failure:
                                                    Text("照片暫時無法顯示")
                                                        .font(.system(size: 13))
                                                        .foregroundColor(AppTheme.textSecondary)
                                                default:
                                                    ProgressView().frame(maxWidth: .infinity, minHeight: 160)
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

                            if !order.salaNote.isEmpty {
                                SalaWindowCard(title: "Sala 燭光能量解讀與祝福", accentColor: AppTheme.bronzeGold) {
                                    Text(order.salaNote)
                                        .font(.system(size: 15))
                                        .foregroundColor(AppTheme.espressoInk)
                                        .lineSpacing(6)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                        } else {
                            MysticalCardContainer {
                                VStack(spacing: 10) {
                                    Image(systemName: "flame")
                                        .font(.system(size: 28))
                                        .foregroundColor(AppTheme.bronzeGold)
                                    Text("你的心願已妥善收錄")
                                        .font(.system(size: 16, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)
                                    Text("Sala 將於「\(order.ritualDate)」為你親手點燃 \(order.displayTheme) 蠟燭，儀式完成後實拍照與祝福解讀就會顯示在這裡。")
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
            .navigationTitle("燭光許願詳情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .foregroundColor(AppTheme.espressoInk)
                }
            }
            .sheet(isPresented: $showPhotoZoom) {
                if let url = order.photoURL {
                    RemotePhotoZoomSheet(url: url, title: "本月點蠟燭實拍照")
                }
            }
        }
    }
}
