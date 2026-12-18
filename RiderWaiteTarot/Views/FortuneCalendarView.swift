import SwiftUI

/// 每日運勢小日曆 ＋ 每週不重複心語小總結
struct FortuneCalendarView: View {
    @EnvironmentObject private var storage: ReadingStorage
    @EnvironmentObject private var profileStore: UserProfileStore

    @State private var displayedMonth: Date = Date()
    @State private var selectedDate: Date = Date()
    @State private var summaryWeekDate: Date = Date()
    @State private var shareWeeklySummary: WeeklySummary?

    private let calendar: Calendar = {
        var cal = Calendar.current
        cal.firstWeekday = 2 // 週一起始
        return cal
    }()

    private let weekdayHeaders = ["一", "二", "三", "四", "五", "六", "日"]

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .tarot)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    monthlyCalendarCard
                    selectedDayDetailCard
                    weeklySummaryCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 36)
            }
        }
        .navigationTitle("運勢日曆與週報")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shareWeeklySummary) { summary in
            SalaStoryShareSheet(
                payload: .weeklySummary(summary: summary, userName: profileStore.displayName)
            )
        }
    }

    // MARK: - 小日曆卡片

    private var monthlyCalendarCard: some View {
        let drawnKeys = storage.dailyFortuneDateKeys()
        let days = daysInDisplayedMonth()

        return SalaWindowCard(title: "每日運勢抽牌日曆", accentColor: AppTheme.sageAccent) {
            VStack(spacing: 14) {
                // 月份切換列
                HStack {
                    Button {
                        HapticManager.lightTap()
                        shiftMonth(by: -1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(AppTheme.espressoInk)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(AppTheme.creamMid))
                    }

                    Spacer()

                    Text(monthYearTitle(for: displayedMonth))
                        .font(.system(size: 17, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)

                    Spacer()

                    Button {
                        HapticManager.lightTap()
                        shiftMonth(by: 1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(AppTheme.espressoInk)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(AppTheme.creamMid))
                    }
                }

                // 星期標頭
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 6) {
                    ForEach(weekdayHeaders, id: \.self) { label in
                        Text(label)
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.textSecondary)
                            .frame(height: 22)
                    }
                }

                // 日期格
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                    ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                        if let day {
                            let key = DailyScoreEngine.dateString(for: day)
                            let hasDraw = drawnKeys.contains(key)
                            let isSelected = calendar.isDate(day, inSameDayAs: selectedDate)
                            let isToday = calendar.isDateInToday(day)

                            Button {
                                HapticManager.lightTap()
                                selectedDate = day
                                summaryWeekDate = day
                            } label: {
                                VStack(spacing: 3) {
                                    Text("\(calendar.component(.day, from: day))")
                                        .font(.system(size: 14, weight: isSelected || isToday ? .bold : .medium, design: .rounded))
                                        .foregroundColor(
                                            isSelected
                                                ? .white
                                                : (isToday ? AppTheme.sageAccent : AppTheme.espressoInk)
                                        )

                                    Circle()
                                        .fill(
                                            hasDraw
                                                ? (isSelected ? Color.white : AppTheme.sageAccent)
                                                : Color.clear
                                        )
                                        .frame(width: 5, height: 5)
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(
                                            isSelected
                                                ? AppTheme.sageAccent
                                                : (hasDraw ? AppTheme.sageTint.opacity(0.65) : Color.clear)
                                        )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(
                                            isToday && !isSelected ? AppTheme.sageAccent.opacity(0.75) : Color.clear,
                                            lineWidth: 1.2
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            Color.clear.frame(height: 40)
                        }
                    }
                }

                HStack(spacing: 14) {
                    HStack(spacing: 5) {
                        Circle().fill(AppTheme.sageAccent).frame(width: 6, height: 6)
                        Text("已記錄每日運勢牌")
                            .font(.system(size: 11.5))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Spacer()
                    Text("點選日期可檢視當日抽牌與對應週報")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.85))
                }
                .padding(.top, 2)
            }
        }
    }

    // MARK: - 選定日期的每日運勢抽牌紀錄

    private var selectedDayDetailCard: some View {
        let dailyRecord = storage.dailyFortuneRecord(on: selectedDate)
        let drawn = dailyRecord?.drawnTarotCards.first
        let score = DailyScoreEngine.compute(
            for: profileStore.displayName,
            on: selectedDate,
            drawnCard: drawn,
            birthDate: profileStore.profile?.birthDate
        )

        return MysticalCardContainer(borderColor: AppTheme.sageAccent.opacity(0.32)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedDateTitle(selectedDate))
                            .font(.system(size: 15, weight: .bold, design: .serif))
                            .foregroundColor(AppTheme.espressoInk)
                        Text("\(profileStore.displayName) 的整體運勢值：\(score.score) 分 · \(score.levelTitle)")
                            .font(.system(size: 12.5, weight: .medium, design: .rounded))
                            .foregroundColor(AppTheme.sageAccent)
                    }
                    Spacer()
                    Text("\(score.score)")
                        .font(.system(size: 20, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.sageAccent)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(AppTheme.sageTint))
                }

                Divider().background(AppTheme.subtleLine)

                if let drawn {
                    HStack(alignment: .top, spacing: 14) {
                        TarotCardFaceView(card: drawn.card, isReversed: drawn.isReversed, compact: true)
                            .frame(width: 66, height: 99)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("\(drawn.card.displayTitle) · \(drawn.orientationLabel)")
                                .font(.system(size: 16, weight: .bold, design: .serif))
                                .foregroundColor(AppTheme.espressoInk)

                            FlowKeywordRow(
                                keywords: Array(drawn.activeMeaning.keywords.prefix(3)),
                                accentColor: AppTheme.sageAccent,
                                tintColor: AppTheme.sageTint
                            )

                            Text(drawn.activeMeaning.dailyFortune)
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(3)
                                .lineSpacing(3)
                        }
                    }
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: "sun.max")
                            .font(.system(size: 18))
                            .foregroundColor(AppTheme.antiqueGold)
                        Text(
                            calendar.isDateInToday(selectedDate)
                                ? "今天還沒抽每日運勢牌喔，回到首頁「01 每日運勢」抽一張記錄下來吧～"
                                : "這一天沒有每日運勢抽牌紀錄，但仍為你保留當日的姓名運勢參考值。"
                        )
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineSpacing(4)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    // MARK: - 每週心語小總結（不重複）

    private var weeklySummaryCard: some View {
        let summary = WeeklySummaryEngine.shared.summary(
            for: summaryWeekDate,
            userName: profileStore.displayName,
            birthDate: profileStore.profile?.birthDate,
            allRecords: storage.records
        )

        return SalaWindowCard(
            title: "每週心語小總結 · \(summary.weekRangeTitle)",
            accentColor: AppTheme.lavenderAccent,
            fillColor: Color.white
        ) {
            VStack(alignment: .leading, spacing: 14) {
                // 週次切換
                HStack {
                    Button {
                        HapticManager.lightTap()
                        if let prev = calendar.date(byAdding: .weekOfYear, value: -1, to: summaryWeekDate) {
                            summaryWeekDate = prev
                        }
                    } label: {
                        Label("上一週", systemImage: "chevron.left")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(AppTheme.lavenderAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(AppTheme.lavenderTint))
                    }

                    Spacer()

                    Text("週均運勢 \(summary.averageScore) 分 · 記錄 \(summary.recordCount) 次")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundColor(AppTheme.textSecondary)

                    Spacer()

                    Button {
                        HapticManager.lightTap()
                        if let next = calendar.date(byAdding: .weekOfYear, value: 1, to: summaryWeekDate) {
                            summaryWeekDate = next
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Text("下一週")
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(AppTheme.lavenderAccent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(AppTheme.lavenderTint))
                    }
                    .disabled(calendar.isDate(summaryWeekDate, equalTo: Date(), toGranularity: .weekOfYear))
                    .opacity(calendar.isDate(summaryWeekDate, equalTo: Date(), toGranularity: .weekOfYear) ? 0.35 : 1.0)
                }

                Text("「\(summary.headline)」")
                    .font(.system(size: 17.5, weight: .bold, design: .serif))
                    .foregroundColor(AppTheme.espressoInk)

                VStack(alignment: .leading, spacing: 8) {
                    Text("這週你在意的事")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.lavenderAccent)
                    Text(summary.worryObservation)
                        .font(.system(size: 14.5))
                        .foregroundColor(AppTheme.textPrimary)
                        .lineSpacing(5)
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.lavenderTint.opacity(0.45))
                )

                VStack(alignment: .leading, spacing: 6) {
                    Text("薩拉給你的結果預告")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(AppTheme.bronzeGold)
                    Text(summary.outcomePromise)
                        .font(.system(size: 14.5))
                        .foregroundColor(AppTheme.textPrimary)
                        .lineSpacing(6)
                }

                Divider().background(AppTheme.subtleLine)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.antiqueGold)
                        .padding(.top, 2)
                    Text(summary.closingNote)
                        .font(.system(size: 13.5, weight: .semibold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                }

                Button {
                    HapticManager.lightTap()
                    shareWeeklySummary = summary
                } label: {
                    Label("分享本週心語 IG 限動卡", systemImage: "square.and.arrow.up")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppTheme.lavenderAccent))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - 日期輔助

    private func shiftMonth(by value: Int) {
        if let updated = calendar.date(byAdding: .month, value: value, to: displayedMonth) {
            displayedMonth = updated
        }
    }

    private func monthYearTitle(for date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hant_TW")
        df.dateFormat = "yyyy 年 M 月"
        return df.string(from: date)
    }

    private func selectedDateTitle(_ date: Date) -> String {
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hant_TW")
        df.dateFormat = "M 月 d 日 EEEE"
        return df.string(from: date)
    }

    private func daysInDisplayedMonth() -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: displayedMonth),
              let dayRange = calendar.range(of: .day, in: .month, for: displayedMonth) else {
            return []
        }

        let firstDay = monthInterval.start
        // 將 weekday 轉為週一=0 ... 週日=6
        let weekday = calendar.component(.weekday, from: firstDay)
        let leadingEmpty = (weekday + 5) % 7

        var result: [Date?] = Array(repeating: nil, count: leadingEmpty)
        for day in dayRange {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDay) {
                result.append(date)
            }
        }
        return result
    }
}
