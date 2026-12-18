import SwiftUI

/// 個人完整星盤小卡（太陽、月亮、上升、水星、金星）
struct NatalChartSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var profileStore: UserProfileStore
    @StateObject private var notifications = NotificationManager.shared
    @StateObject private var soundManager = SoundEffectManager.shared
    @State private var showShareSheet = false
    @State private var showAuthUpgradeSheet = false
    let onEditProfile: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                StarfieldBackgroundView(mode: .tarot)

                if let profile = profileStore.profile, let chart = profileStore.natalChart {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            // 總覽手繪視窗卡
                            SalaWindowCard(title: "星座小知識 · 個人星盤", accentColor: AppTheme.lavenderAccent) {
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack(alignment: .center) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("\(profile.name) 的星盤檔案")
                                                .font(.system(size: 20, weight: .bold, design: .serif))
                                                .foregroundColor(AppTheme.espressoInk)
                                            Text("生日：\(profile.formattedBirthday)\(profile.hasExactBirthTime ? " · \(profile.birthRegion.rawValue)" : "（未填出生時間）")")
                                                .font(.system(size: 12.5))
                                                .foregroundColor(AppTheme.textSecondary)
                                        }
                                        Spacer()
                                        Text(chart.dominantElement.rawValue)
                                            .font(.system(size: 12, weight: .bold, design: .rounded))
                                            .foregroundColor(AppTheme.lavenderAccent)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(Capsule().fill(AppTheme.lavenderTint))
                                    }

                                    Divider().background(AppTheme.subtleLine)

                                    Text(chart.personalSummary)
                                        .font(.system(size: 14.5))
                                        .foregroundColor(AppTheme.textPrimary)
                                        .lineSpacing(5)

                                    if chart.isMoonNearBoundary {
                                        HStack(alignment: .top, spacing: 6) {
                                            Image(systemName: "info.circle")
                                                .font(.system(size: 12.5))
                                                .foregroundColor(AppTheme.bronzeGold)
                                                .padding(.top, 2)
                                            Text("你的出生日剛好接近月亮換座交界，補填具體出生時間可以更精準定位月亮與上升星座喔～")
                                                .font(.system(size: 12))
                                                .foregroundColor(AppTheme.textSecondary)
                                                .lineSpacing(3)
                                        }
                                        .padding(10)
                                        .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.warmYellowTint.opacity(0.65)))
                                    }
                                }
                            }

                            // 太陽星座
                            planetCard(
                                icon: "sun.max.fill",
                                roleTitle: "太陽星座",
                                roleSubtitle: "外在核心性格・人生主軸",
                                placement: chart.sun,
                                description: chart.sun.sign.sunTrait,
                                accent: AppTheme.bronzeGold,
                                tint: AppTheme.warmYellowTint
                            )

                            // 月亮星座
                            planetCard(
                                icon: "moon.fill",
                                roleTitle: "月亮星座",
                                roleSubtitle: "內在情緒・安全感與潛意識",
                                placement: chart.moon,
                                description: chart.moon.sign.moonTrait,
                                accent: AppTheme.lavenderAccent,
                                tint: AppTheme.lavenderTint
                            )

                            // 上升星座
                            if let rising = chart.rising {
                                planetCard(
                                    icon: "arrow.up.circle.fill",
                                    roleTitle: "上升星座",
                                    roleSubtitle: "第一印象・氣質面具與人生起點",
                                    placement: rising,
                                    description: rising.sign.risingTrait,
                                    accent: AppTheme.sageAccent,
                                    tint: AppTheme.sageTint
                                )
                            } else {
                                MysticalCardContainer(borderColor: AppTheme.sageAccent.opacity(0.42), backgroundColor: AppTheme.sageTint.opacity(0.35)) {
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            Image(systemName: "arrow.up.circle")
                                                .font(.system(size: 18))
                                                .foregroundColor(AppTheme.sageAccent)
                                            Text("上升星座 · 尚未解鎖")
                                                .font(.system(size: 16, weight: .bold, design: .serif))
                                                .foregroundColor(AppTheme.espressoInk)
                                            Spacer()
                                        }
                                        Text("上升星座每兩小時就會變化一次，只要補填「具體出生時間」，Sala 就能立刻幫你算出精準的上升星座與度數喔～")
                                            .font(.system(size: 13.5))
                                            .foregroundColor(AppTheme.textSecondary)
                                            .lineSpacing(4)

                                        Button("補填出生時間解鎖上升星座") {
                                            dismiss()
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                                onEditProfile()
                                            }
                                        }
                                        .buttonStyle(GoldPrimaryButtonStyle(accentColor: AppTheme.sageAccent))
                                        .padding(.top, 2)
                                    }
                                }
                            }

                            // 水星星座
                            planetCard(
                                icon: "message.fill",
                                roleTitle: "水星星座",
                                roleSubtitle: "思考邏輯・表達與溝通風格",
                                placement: chart.mercury,
                                description: chart.mercury.sign.mercuryTrait,
                                accent: AppTheme.oliveTaupe,
                                tint: AppTheme.creamBottom
                            )

                            // 金星星座
                            planetCard(
                                icon: "heart.fill",
                                roleTitle: "金星星座",
                                roleSubtitle: "愛情觀・美感偏好與吸引力",
                                placement: chart.venus,
                                description: chart.venus.sign.venusTrait,
                                accent: AppTheme.roseAccent,
                                tint: AppTheme.roseTint
                            )

                            // 分享星盤 IG 限動卡
                            Button {
                                HapticManager.lightTap()
                                showShareSheet = true
                            } label: {
                                Label("生成我的星盤三巨頭 IG 分享卡", systemImage: "square.and.arrow.up")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(AppTheme.lavenderAccent)
                                    )
                            }
                            .buttonStyle(.plain)

                            // 儀式音效與每日溫柔提醒設定
                            MysticalCardContainer(borderColor: AppTheme.espressoInk.opacity(0.16)) {
                                VStack(spacing: 12) {
                                    Toggle(isOn: $soundManager.isSoundEnabled) {
                                        Label("抽牌與翻牌儀式音效", systemImage: "speaker.wave.2")
                                            .font(.system(size: 14, weight: .semibold, design: .serif))
                                            .foregroundColor(AppTheme.espressoInk)
                                    }
                                    .tint(AppTheme.bronzeGold)

                                    Divider().background(AppTheme.subtleLine)

                                    Toggle(isOn: $notifications.isDailyReminderEnabled) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Label("每日溫柔抽牌提醒", systemImage: "bell.badge")
                                                .font(.system(size: 14, weight: .semibold, design: .serif))
                                                .foregroundColor(AppTheme.espressoInk)
                                            Text("每天 \(notifications.formattedTime) 提醒你抽一張今日指引")
                                                .font(.system(size: 11.5))
                                                .foregroundColor(AppTheme.textSecondary)
                                        }
                                    }
                                    .tint(AppTheme.sageAccent)
                                }
                            }

                            if profileStore.isGuest {
                                Button {
                                    HapticManager.lightTap()
                                    showAuthUpgradeSheet = true
                                } label: {
                                    Label("綁定／登入 Sala 會員帳號（預約親算必備）", systemImage: "person.badge.plus")
                                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                                        .foregroundColor(AppTheme.espressoInk)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 13)
                                        .background(
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .fill(AppTheme.sageTint.opacity(0.75))
                                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.sageAccent.opacity(0.4), lineWidth: 1))
                                        )
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                dismiss()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    onEditProfile()
                                }
                            } label: {
                                Label("修改生日或出生時間", systemImage: "pencil")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundColor(AppTheme.espressoInk)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(Color.white)
                                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.espressoInk.opacity(0.25), lineWidth: 1))
                                    )
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 10)
                        .padding(.bottom, 32)
                    }
                }
            }
            .navigationTitle("我的專屬星盤")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(AppTheme.espressoInk)
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let chart = profileStore.natalChart {
                    SalaStoryShareSheet(
                        payload: .natalChart(chart: chart, userName: profileStore.displayName)
                    )
                }
            }
            .sheet(isPresented: $showAuthUpgradeSheet) {
                WelcomeLoginView(
                    isModal: true,
                    modalSubtitle: "綁定 Sala 帳號後即可預約親算與每月點蠟燭儀式",
                    initialMode: .register
                )
                .environmentObject(profileStore)
            }
        }
    }

    private func planetCard(
        icon: String,
        roleTitle: String,
        roleSubtitle: String,
        placement: ZodiacPlacement,
        description: String,
        accent: Color,
        tint: Color
    ) -> some View {
        MysticalCardContainer(borderColor: accent.opacity(0.32)) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(tint)
                            .frame(width: 42, height: 42)
                        Image(systemName: icon)
                            .font(.system(size: 17))
                            .foregroundColor(accent)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(roleTitle)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(accent)
                        Text(roleSubtitle)
                            .font(.system(size: 11.5))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(placement.sign.symbol) \(placement.sign.nameZH)")
                            .font(.system(size: 17, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        Text("\(placement.sign.element.rawValue) · \(placement.formattedDegree)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }

                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(AppTheme.textPrimary)
                    .lineSpacing(4.5)
            }
        }
    }
}
