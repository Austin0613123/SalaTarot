import SwiftUI

enum AppDestination: Hashable {
    case dailyFortune
    case questionReading
    case angelGuidance
    case salaConsultation
    case salaCandle
    case cardGallery
    case calendar
    case history
}

struct HomeView: View {
    @EnvironmentObject private var storage: ReadingStorage
    @EnvironmentObject private var profileStore: UserProfileStore
    @StateObject private var inbox = SalaInboxBadgeStore.shared

    @State private var path = NavigationPath()
    @State private var showProfileSheet = false
    @State private var showNatalChartSheet = false
    @State private var showAuthUpgradeSheet = false
    @State private var showDeleteAccountConfirm = false

    @State private var editingName = ""
    @State private var editingBirthDate = Date()
    @State private var editingHasBirthTime = false
    @State private var editingBirthTime = Date()
    @State private var editingRegion: BirthRegion = .macauHK

    private var personalFortune: DailyPersonalFortune {
        DailyScoreEngine.compute(
            for: profileStore.displayName,
            on: Date(),
            drawnCard: storage.todayDailyRecord?.drawnTarotCards.first,
            birthDate: profileStore.profile?.birthDate
        )
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                StarfieldBackgroundView(mode: .tarot)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        headerSection
                        optionsSection
                        salaServicesSection
                        discoveryRowSection
                        salaInstagramFooter
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        HapticManager.lightTap()
                        openProfileEditor()
                    } label: {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(AppTheme.espressoInk)
                    }
                }

                ToolbarItem(placement: .principal) {
                    Text("@sala_tarot")
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.bronzeGold)
                        .fixedSize()
                }

                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button {
                            HapticManager.lightTap()
                            path.append(AppDestination.calendar)
                        } label: {
                            Image(systemName: "calendar")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(AppTheme.espressoInk)
                        }

                        Button {
                            HapticManager.lightTap()
                            path.append(AppDestination.history)
                        } label: {
                            Image(systemName: "book.closed")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundColor(AppTheme.espressoInk)
                        }
                    }
                }
            }
            .navigationDestination(for: AppDestination.self) { destination in
                switch destination {
                case .dailyFortune:
                    DailyFortuneView()
                case .questionReading:
                    QuestionReadingView()
                case .angelGuidance:
                    AngelGuidanceView()
                case .salaConsultation:
                    SalaConsultationView()
                case .salaCandle:
                    SalaCandleView()
                case .cardGallery:
                    CardGalleryView()
                case .calendar:
                    FortuneCalendarView()
                case .history:
                    HistoryView()
                }
            }
            .task {
                await inbox.refresh(token: profileStore.authToken)
            }
            .onChange(of: path.count) { _, newCount in
                if newCount == 0 {
                    Task { await inbox.refresh(token: profileStore.authToken) }
                }
            }
            .sheet(isPresented: $showProfileSheet) {
                profileEditSheet
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showNatalChartSheet) {
                NatalChartSheetView {
                    openProfileEditor()
                }
                .environmentObject(profileStore)
            }
            .sheet(isPresented: $showAuthUpgradeSheet) {
                WelcomeLoginView(
                    isModal: true,
                    modalSubtitle: "綁定 Sala 會員帳號後，即可預約親算與每月點蠟燭儀式",
                    initialMode: .register
                )
                .environmentObject(profileStore)
            }
        }
        .tint(AppTheme.espressoInk)
    }

    private func openProfileEditor() {
        if let profile = profileStore.profile {
            editingName = profile.name
            editingBirthDate = profile.birthDate
            editingHasBirthTime = profile.hasExactBirthTime
            editingRegion = profile.birthRegion
            var comps = DateComponents()
            comps.hour = profile.birthHour
            comps.minute = profile.birthMinute
            editingBirthTime = Calendar(identifier: .gregorian).date(from: comps) ?? Date()
        }
        showProfileSheet = true
    }

    /// 復刻 @sala_tarot 置頂手繪視窗品牌標頭 ＋ 個人星盤三巨頭 ＋ 每日整體運勢值
    private var headerSection: some View {
        let fortune = personalFortune
        let chart = profileStore.natalChart

        return SalaWindowCard(title: "Sala 薩拉 · \(storage.formattedTodayDisplay)", accentColor: AppTheme.espressoInk) {
            VStack(spacing: 13) {
                HStack(spacing: 12) {
                    SalaSunEyeEmblem(size: 46, color: AppTheme.bronzeGold)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sala")
                            .font(.system(size: 27, weight: .bold, design: .serif))
                            .tracking(3)
                            .foregroundColor(AppTheme.espressoInk)
                        Text("你好，\(profileStore.displayName) · 歡迎回來")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Spacer()

                    // 今日個人運勢值圓環
                    ZStack {
                        Circle()
                            .stroke(AppTheme.creamBottom, lineWidth: 5)
                            .frame(width: 58, height: 58)
                        Circle()
                            .trim(from: 0, to: CGFloat(fortune.score) / 100.0)
                            .stroke(AppTheme.sageAccent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 58, height: 58)
                        VStack(spacing: -2) {
                            Text("\(fortune.score)")
                                .font(.system(size: 17, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.espressoInk)
                            Text("運勢值")
                                .font(.system(size: 8.5, weight: .medium))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                }

                // 專屬個人星座列（太陽・月亮・上升＋點擊展開完整星盤）
                if let chart {
                    Button {
                        HapticManager.lightTap()
                        showNatalChartSheet = true
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("我的星盤 · 太陽 / 月亮 / 上升")
                                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                    .foregroundColor(AppTheme.lavenderAccent)
                                Spacer()
                                HStack(spacing: 3) {
                                    Text("完整星盤（含水金星）")
                                        .font(.system(size: 11, weight: .medium))
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 10, weight: .semibold))
                                }
                                .foregroundColor(AppTheme.lavenderAccent)
                            }

                            HStack(spacing: 8) {
                                zodiacMiniPill(
                                    label: "太陽",
                                    value: "\(chart.sun.sign.symbol) \(chart.sun.sign.shortName)",
                                    accent: AppTheme.bronzeGold,
                                    tint: AppTheme.warmYellowTint
                                )
                                zodiacMiniPill(
                                    label: "月亮",
                                    value: "\(chart.moon.sign.symbol) \(chart.moon.sign.shortName)",
                                    accent: AppTheme.lavenderAccent,
                                    tint: AppTheme.lavenderTint
                                )
                                zodiacMiniPill(
                                    label: "上升",
                                    value: chart.rising.map { "\($0.sign.symbol) \($0.sign.shortName)" } ?? "補填時間",
                                    accent: AppTheme.sageAccent,
                                    tint: AppTheme.sageTint
                                )
                            }
                        }
                        .padding(11)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(AppTheme.lavenderTint.opacity(0.32))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(AppTheme.lavenderAccent.opacity(0.26), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }

                // 個人今日整體運勢值細節條
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(fortune.levelTitle)
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .foregroundColor(AppTheme.sageAccent)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(AppTheme.sageTint))

                        Text("# \(fortune.energyKeyword)")
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.bronzeGold)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(AppTheme.warmYellowTint.opacity(0.85)))

                        Spacer()

                        Text(fortune.luckyElement)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Text(fortune.gentleWhisper)
                        .font(.system(size: 12.5))
                        .foregroundColor(AppTheme.textPrimary.opacity(0.9))
                        .lineSpacing(3)

                    HStack(spacing: 6) {
                        Image(systemName: "moon.stars")
                            .font(.system(size: 10.5))
                            .foregroundColor(AppTheme.lavenderAccent)
                        Text("今日月相：\(fortune.lunarPhaseName) · \(fortune.lunarPhaseTip)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .padding(.top, 2)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.creamMid)
                )
            }
        }
    }

    private func zodiacMiniPill(label: String, value: String, accent: Color, tint: Color) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundColor(accent)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .serif))
                .foregroundColor(AppTheme.espressoInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(accent.opacity(0.28), lineWidth: 0.9)
                )
        )
    }

    private var optionsSection: some View {
        VStack(spacing: 13) {
            SalaOptionCard(
                badgeNumber: "01",
                title: "每日運勢",
                subtitle: storage.todayDailyRecord != nil
                    ? "今日已抽牌・點擊重溫今日運勢並收錄於日曆喔～"
                    : "隨機抽一張韋特塔羅牌，揭曉今日運勢並記錄於小日曆",
                iconName: "sun.max",
                accentColor: AppTheme.sageAccent,
                tintColor: AppTheme.sageTint,
                statusBadge: storage.todayDailyRecord?.drawnTarotCards.first.map {
                    "今日牌：\($0.card.nameZH) · \($0.orientationLabel)"
                } ?? "隨機抽 1 張"
            ) {
                HapticManager.mediumImpact()
                path.append(AppDestination.dailyFortune)
            }

            SalaOptionCard(
                badgeNumber: "02",
                title: "問題占卜",
                subtitle: "輸入心中疑惑，選擇單張或三張牌陣，憑直覺親手抽牌解讀",
                iconName: "rectangle.stack",
                accentColor: AppTheme.lavenderAccent,
                tintColor: AppTheme.lavenderTint,
                statusBadge: "單張 / 三張牌陣"
            ) {
                HapticManager.mediumImpact()
                path.append(AppDestination.questionReading)
            }

            SalaOptionCard(
                badgeNumber: "03",
                title: "天使建議牌",
                subtitle: "關於今天人生的苦惱，從 24 張天使卡抽一張溫柔治癒建議",
                iconName: "heart",
                accentColor: AppTheme.roseAccent,
                tintColor: AppTheme.roseTint,
                statusBadge: "今日人生苦惱 · 心語指引"
            ) {
                HapticManager.mediumImpact()
                path.append(AppDestination.angelGuidance)
            }
        }
    }

    /// Sala 店主親算 ＋ 每月點蠟燭儀式（Apple Store 內購專屬服務區）
    private var salaServicesSection: some View {
        VStack(spacing: 12) {
            salaPersonalReadingBanner
            salaCandleBanner
        }
    }

    /// 預約店主 Sala 親自抽牌（Apple Store 內購專屬占卜入口，含未讀回信紅點）
    private var salaPersonalReadingBanner: some View {
        Button {
            HapticManager.mediumImpact()
            path.append(AppDestination.salaConsultation)
        } label: {
            HStack(spacing: 14) {
                ZStack(alignment: .topTrailing) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.roseTint)
                            .frame(width: 48, height: 48)
                        Image(systemName: "sparkles")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(AppTheme.roseAccent)
                    }
                    if inbox.unreadConsultationCount > 0 {
                        Text("\(inbox.unreadConsultationCount)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 18, height: 18)
                            .background(Circle().fill(AppTheme.roseAccent))
                            .offset(x: 5, y: -5)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("預約 Sala 親自抽牌解答")
                            .font(.system(size: 15, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        Text(inbox.unreadConsultationCount > 0 ? "Sala 已回信" : "專屬親算")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(inbox.unreadConsultationCount > 0 ? AppTheme.sageAccent : AppTheme.roseAccent))
                    }
                    Text(inbox.unreadConsultationCount > 0
                         ? "你有一封來自 Sala 的火漆解牌回信，點擊立刻拆封！"
                         : "由店主親自抽牌並附上實抽牌面、文字與語音解答")
                        .font(.system(size: 12.2))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(AppTheme.roseAccent)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.roseSoft.opacity(0.75), lineWidth: 1.3)
                    )
                    .shadow(color: AppTheme.roseAccent.opacity(0.08), radius: 10, x: 0, y: 5)
            )
        }
        .buttonStyle(.plain)
    }

    /// 每月固定一次「Sala 許願點蠟燭儀式」入口
    private var salaCandleBanner: some View {
        Button {
            HapticManager.mediumImpact()
            path.append(AppDestination.salaCandle)
        } label: {
            HStack(spacing: 14) {
                ZStack(alignment: .topTrailing) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.warmYellowTint)
                            .frame(width: 48, height: 48)
                        Image(systemName: "flame.fill")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(AppTheme.bronzeGold)
                    }
                    if inbox.unreadCandleCount > 0 {
                        Text("\(inbox.unreadCandleCount)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 18, height: 18)
                            .background(Circle().fill(AppTheme.roseAccent))
                            .offset(x: 5, y: -5)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Sala 許願點蠟燭")
                            .font(.system(size: 15, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                            .lineLimit(1)
                        Text(inbox.unreadCandleCount > 0 ? "燭光已點燃" : "每月一次")
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppTheme.bronzeGold))
                            .fixedSize()
                    }
                    Text(inbox.unreadCandleCount > 0
                         ? "Sala 已上傳你的本月燭火實拍照與祝福，點擊查看"
                         : "下次點燭：\(inbox.nextCandleDate) · 支援單次預約與月費守護")
                        .font(.system(size: 12.2))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(AppTheme.bronzeGold)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.antiqueGold.opacity(0.58), lineWidth: 1.3)
                    )
                    .shadow(color: AppTheme.bronzeGold.opacity(0.08), radius: 10, x: 0, y: 5)
            )
        }
        .buttonStyle(.plain)
    }

    /// 探索與留存雙入口：運勢小日曆週報 ＋ 78 張我的牌靈圖鑑
    private var discoveryRowSection: some View {
        VStack(spacing: 12) {
            calendarAndWeeklyBanner
            cardGalleryBanner
        }
    }

    private var cardGalleryBanner: some View {
        let unlockedCount = storage.unlockedTarotCardIDs.count
        let streak = storage.currentStreakDays

        return Button {
            HapticManager.mediumImpact()
            path.append(AppDestination.cardGallery)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.lavenderTint)
                        .frame(width: 48, height: 48)
                    Image(systemName: "square.grid.3x3.fill")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(AppTheme.lavenderAccent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("我的牌靈圖鑑")
                            .font(.system(size: 14.5, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        Text("已相遇 \(unlockedCount) / 78")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.lavenderAccent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppTheme.lavenderTint))
                    }
                    Text(streak > 0
                         ? "已連續抽牌 \(streak) 天・點亮屬於你的全套 Sala 韋特牌庫"
                         : "每次抽牌自動收錄解鎖，近距離欣賞每張手繪插畫與牌義")
                        .font(.system(size: 12.2))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(AppTheme.lavenderAccent)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.lavenderAccent.opacity(0.32), lineWidth: 1.1)
                    )
                    .shadow(color: AppTheme.espressoInk.opacity(0.04), radius: 8, x: 0, y: 4)
            )
        }
        .buttonStyle(.plain)
    }

    /// 小日曆與每週心語總結快速入口卡
    private var calendarAndWeeklyBanner: some View {
        let drawnDaysCount = storage.dailyFortuneDateKeys().count
        let weekly = WeeklySummaryEngine.shared.summary(
            for: Date(),
            userName: profileStore.displayName,
            birthDate: profileStore.profile?.birthDate,
            allRecords: storage.records
        )

        return Button {
            HapticManager.mediumImpact()
            path.append(AppDestination.calendar)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.warmYellowTint)
                        .frame(width: 48, height: 48)
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(AppTheme.bronzeGold)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("運勢日曆・每週心語")
                            .font(.system(size: 14.5, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                            .lineLimit(1)
                        Text("已記錄 \(drawnDaysCount) 天")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.bronzeGold)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppTheme.warmYellowTint))
                            .fixedSize()
                    }
                    Text("本週主題：「\(weekly.headline)」")
                        .font(.system(size: 12.5))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(AppTheme.bronzeGold)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.antiqueGold.opacity(0.45), lineWidth: 1.1)
                    )
                    .shadow(color: AppTheme.espressoInk.opacity(0.05), radius: 8, x: 0, y: 4)
            )
        }
        .buttonStyle(.plain)
    }

    /// 專屬 @sala_tarot IG 預約引導頁尾
    private var salaInstagramFooter: some View {
        VStack(spacing: 10) {
            Link(destination: AppTheme.salaInstagramURL) {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 14))
                        .foregroundColor(AppTheme.bronzeGold)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("追蹤 Sala 薩拉官方 Instagram")
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.espressoInk)
                        Text("IG @sala_tarot · 日常心語・星座與靈性小知識")
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Spacer()

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(AppTheme.bronzeGold)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white.opacity(0.9))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(AppTheme.antiqueGold.opacity(0.42), lineWidth: 1)
                        )
                )
            }

            Text("依據 1909 年經典韋特塔羅體系（完整 78 張大小阿爾克那・正逆位）\n抽牌紀錄與日曆僅儲存於本機，供日常療癒參考")
                .font(.system(size: 11))
                .foregroundColor(AppTheme.textSecondary.opacity(0.8))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.top, 2)
    }

    private var profileEditSheet: some View {
        NavigationStack {
            ZStack {
                AppTheme.creamMid.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("帳號狀態")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(AppTheme.textSecondary)
                            Spacer()
                            if profileStore.isGuest {
                                Button("綁定會員帳號") {
                                    showProfileSheet = false
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                        showAuthUpgradeSheet = true
                                    }
                                }
                                .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                .foregroundColor(AppTheme.sageAccent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(AppTheme.sageTint))
                            } else {
                                Text(profileStore.username)
                                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(Color.white))
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("名字或暱稱")
                                .font(.system(size: 13.5, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.espressoInk)
                            TextField("輸入名字或暱稱", text: $editingName)
                                .font(.system(size: 15.5, weight: .medium, design: .rounded))
                                .foregroundColor(AppTheme.espressoInk)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color.white)
                                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.espressoInk.opacity(0.22), lineWidth: 1))
                                )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("出生日期")
                                .font(.system(size: 13.5, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.espressoInk)
                            DatePicker(
                                "生日",
                                selection: $editingBirthDate,
                                in: ...Date(),
                                displayedComponents: .date
                            )
                            .labelsHidden()
                            .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
                            .tint(AppTheme.bronzeGold)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Toggle(isOn: $editingHasBirthTime.animation()) {
                                Text("具體出生時間（可選）")
                                    .font(.system(size: 14, weight: .bold, design: .serif))
                                    .foregroundColor(AppTheme.espressoInk)
                            }
                            .tint(AppTheme.lavenderAccent)

                            if editingHasBirthTime {
                                VStack(spacing: 10) {
                                    HStack {
                                        Text("出生時間")
                                            .font(.system(size: 13.5))
                                            .foregroundColor(AppTheme.textSecondary)
                                        Spacer()
                                        DatePicker("", selection: $editingBirthTime, displayedComponents: .hourAndMinute)
                                            .labelsHidden()
                                            .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
                                            .tint(AppTheme.lavenderAccent)
                                    }

                                    HStack {
                                        Text("出生地區")
                                            .font(.system(size: 13.5))
                                            .foregroundColor(AppTheme.textSecondary)
                                        Spacer()
                                        Picker("出生地區", selection: $editingRegion) {
                                            ForEach(BirthRegion.allCases) { region in
                                                Text(region.rawValue).tag(region)
                                            }
                                        }
                                        .pickerStyle(.menu)
                                        .tint(AppTheme.espressoInk)
                                    }
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                            }
                        }

                        if let err = profileStore.errorMessage {
                            Text(err)
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundColor(AppTheme.roseAccent)
                        }

                        Button {
                            let trimmed = editingName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            let cal = Calendar(identifier: .gregorian)
                            let h = cal.component(.hour, from: editingBirthTime)
                            let m = cal.component(.minute, from: editingBirthTime)
                            Task {
                                let ok = await profileStore.updateProfile(
                                    name: trimmed,
                                    birthDate: editingBirthDate,
                                    hasExactBirthTime: editingHasBirthTime,
                                    birthHour: h,
                                    birthMinute: m,
                                    birthRegion: editingRegion
                                )
                                if ok {
                                    HapticManager.success()
                                    showProfileSheet = false
                                }
                            }
                        } label: {
                            if profileStore.isSubmitting {
                                ProgressView().tint(.white)
                            } else {
                                Text("儲存並同步更新")
                            }
                        }
                        .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.espressoInk))
                        .disabled(profileStore.isSubmitting || editingName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .padding(.top, 6)

                        Button {
                            HapticManager.lightTap()
                            showProfileSheet = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                profileStore.signOut()
                            }
                        } label: {
                            Text("登出帳號")
                                .font(.system(size: 13.5, weight: .medium, design: .rounded))
                                .foregroundColor(AppTheme.roseAccent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        }

                        Button(role: .destructive) {
                            HapticManager.lightTap()
                            showDeleteAccountConfirm = true
                        } label: {
                            Text(profileStore.isGuest ? "清除本機訪客資料" : "永久刪除帳號")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundColor(.red.opacity(0.82))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .disabled(profileStore.isSubmitting)

                        Divider().opacity(0.4).padding(.vertical, 4)

                        HStack(spacing: 18) {
                            Link("隱私權政策", destination: SalaAuthAPI.shared.privacyPolicyURL)
                            Link("使用條款", destination: SalaAuthAPI.shared.termsOfUseURL)
                            Link("技術支援", destination: SalaAuthAPI.shared.supportURL)
                        }
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 6)
                    }
                    .padding(22)
                }
            }
            .navigationTitle("個人與星盤資料")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("關閉") {
                        showProfileSheet = false
                    }
                    .foregroundColor(AppTheme.espressoInk)
                }
            }
            .alert(
                profileStore.isGuest ? "清除本機訪客資料？" : "永久刪除帳號？",
                isPresented: $showDeleteAccountConfirm
            ) {
                Button("取消", role: .cancel) {}
                Button("確認刪除", role: .destructive) {
                    Task {
                        let ok = await profileStore.deleteAccount()
                        if ok {
                            HapticManager.success()
                            showProfileSheet = false
                        }
                    }
                }
            } message: {
                Text(
                    profileStore.isGuest
                    ? "將清除您在本機的訪客星盤資料，並返回登入畫面。"
                    : "刪除後，您的會員帳號、星盤資料、塔羅親算與點蠟燭預約紀錄將立即從伺服器永久移除且無法復原。若您有每月點蠟燭訂閱，請記得另於 iPhone「設定 → Apple 帳號 → 訂閱項目」中取消續訂。"
                )
            }
        }
    }
}

private struct SalaOptionCard: View {
    let badgeNumber: String
    let title: String
    let subtitle: String
    let iconName: String
    let accentColor: Color
    let tintColor: Color
    let statusBadge: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 15) {
                ZStack {
                    Circle()
                        .fill(tintColor)
                        .frame(width: 56, height: 56)
                    Circle()
                        .strokeBorder(accentColor.opacity(0.75), lineWidth: 1.6)
                        .frame(width: 56, height: 56)
                    Image(systemName: iconName)
                        .font(.system(size: 21, weight: .medium))
                        .foregroundColor(accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        Text(badgeNumber)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(accentColor)

                        Text(title)
                            .font(.system(size: 18.5, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(AppTheme.textSecondary.opacity(0.7))
                    }

                    Text(subtitle)
                        .font(.system(size: 12.8))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineSpacing(2.5)
                        .multilineTextAlignment(.leading)

                    Text(statusBadge)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(tintColor))
                        .padding(.top, 2)
                }
            }
            .padding(15)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(AppTheme.espressoInk.opacity(0.24), lineWidth: 1.1)
                    )
                    .shadow(color: AppTheme.espressoInk.opacity(0.06), radius: 10, x: 0, y: 5)
            )
        }
        .buttonStyle(.plain)
    }
}
