import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var storage: ReadingStorage
    @State private var showClearConfirm = false
    @State private var selectedRecord: ReadingRecord?

    private let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hant_TW")
        df.dateFormat = "MM/dd HH:mm"
        return df
    }()

    var body: some View {
        ZStack {
            StarfieldBackgroundView(mode: .tarot)

            if storage.records.isEmpty {
                VStack(spacing: 14) {
                    SalaSunEyeEmblem(size: 56, color: AppTheme.antiqueGold)
                    Text("尚未有占卜紀錄")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                    Text("完成每日運勢、問題占卜或天使建議牌後，\nSala 會自動在此離線保存你的靈感足跡。")
                        .font(.system(size: 13.5))
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else {
                List {
                    ForEach(storage.records) { record in
                        Button {
                            HapticManager.lightTap()
                            selectedRecord = record
                        } label: {
                            historyRow(record)
                        }
                        .buttonStyle(.plain)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 7, leading: 16, bottom: 7, trailing: 16))
                    }
                    .onDelete(perform: storage.deleteRecords)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("占卜紀錄")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !storage.records.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("清除") {
                        showClearConfirm = true
                    }
                    .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
        .confirmationDialog("確定要清除所有占卜紀錄嗎？", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("清除全部紀錄", role: .destructive) {
                storage.clearAllRecords()
            }
            Button("取消", role: .cancel) {}
        }
        .sheet(item: $selectedRecord) { record in
            HistoryDetailSheet(record: record)
        }
    }

    private func badgeColor(for category: ReadingCategory) -> (fg: Color, bg: Color) {
        switch category {
        case .dailyFortune:
            return (AppTheme.sageAccent, AppTheme.sageTint)
        case .questionReading:
            return (AppTheme.lavenderAccent, AppTheme.lavenderTint)
        case .angelGuidance:
            return (AppTheme.roseAccent, AppTheme.roseTint)
        }
    }

    private func historyRow(_ record: ReadingRecord) -> some View {
        let colors = badgeColor(for: record.category)
        return MysticalCardContainer(borderColor: colors.fg.opacity(0.32)) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(record.category.rawValue)
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .foregroundColor(colors.fg)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(colors.bg))

                    if let mood = record.worryMood {
                        Text(mood.rawValue)
                            .font(.system(size: 11.5))
                            .foregroundColor(AppTheme.roseAccent)
                    } else if let spread = record.spreadType {
                        Text(spread.title)
                            .font(.system(size: 11.5))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    Spacer()

                    Text(dateFormatter.string(from: record.date))
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(AppTheme.textSecondary)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.7))
                }

                if let question = record.question, !question.isEmpty {
                    Text("問：\(question)")
                        .font(.system(size: 14.5, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.espressoInk)
                }

                if !record.drawnTarotCards.isEmpty {
                    let cardTitles = record.drawnTarotCards.map { "\($0.card.nameZH)（\($0.orientationLabel)）" }.joined(separator: "・")
                    Text("抽牌：\(cardTitles)")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(colors.fg)
                } else if let angel = record.angelCard {
                    Text("天使卡：\(angel.titleZH) · \(angel.titleEN)")
                        .font(.system(size: 14, weight: .bold, design: .serif))
                        .foregroundColor(AppTheme.roseAccent)
                }

                Text(record.summaryText)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(3)
                    .lineSpacing(3)
            }
        }
    }
}

private struct HistoryDetailSheet: View {
    let record: ReadingRecord
    @Environment(\.dismiss) private var dismiss
    @State private var zoomedCard: DrawnTarotCard?

    private let fullDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = Locale(identifier: "zh_Hant_TW")
        df.dateFormat = "yyyy年M月d日 HH:mm"
        return df
    }()

    var body: some View {
        NavigationStack {
            ZStack {
                StarfieldBackgroundView(mode: record.category == .angelGuidance ? .angel : .tarot)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        HStack {
                            Text(record.category.rawValue)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(AppTheme.espressoInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(AppTheme.creamCard))
                            Spacer()
                            Text(fullDateFormatter.string(from: record.date))
                                .font(.system(size: 12.5, design: .monospaced))
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        if let question = record.question, !question.isEmpty {
                            MysticalCardContainer(borderColor: AppTheme.lavenderAccent.opacity(0.35)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("當時的提問")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(AppTheme.lavenderAccent)
                                    Text(question)
                                        .font(.system(size: 16, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }

                        if !record.drawnTarotCards.isEmpty {
                            HStack(spacing: 12) {
                                ForEach(record.drawnTarotCards) { drawn in
                                    VStack(spacing: 6) {
                                        if let pos = drawn.positionTitle {
                                            Text(pos)
                                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                                .foregroundColor(AppTheme.lavenderAccent)
                                        }
                                        Button {
                                            HapticManager.lightTap()
                                            zoomedCard = drawn
                                        } label: {
                                            TarotCardFaceView(
                                                card: drawn.card,
                                                isReversed: drawn.isReversed,
                                                compact: record.drawnTarotCards.count > 1
                                            )
                                            .frame(
                                                width: record.drawnTarotCards.count > 1 ? 104 : 178,
                                                height: record.drawnTarotCards.count > 1 ? 156 : 268
                                            )
                                        }
                                        .buttonStyle(.plain)

                                        Text("\(drawn.card.nameZH)（\(drawn.orientationLabel)）")
                                            .font(.system(size: 12, weight: .semibold, design: .serif))
                                            .foregroundColor(AppTheme.espressoInk)
                                    }
                                }
                            }
                            Text("點擊牌面可放大檢視細節")
                                .font(.system(size: 11.5))
                                .foregroundColor(AppTheme.textSecondary)
                        }

                        if let angel = record.angelCard {
                            AngelCardFaceView(card: angel)
                                .frame(width: 190, height: 274)

                            MysticalCardContainer(borderColor: AppTheme.roseAccent.opacity(0.35)) {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("「\(angel.affirmation)」")
                                        .font(.system(size: 15, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)
                                    Text(angel.guidance)
                                        .font(.system(size: 14))
                                        .foregroundColor(AppTheme.textSecondary)
                                        .lineSpacing(4)
                                    Text("今日微行動：\(angel.smallAction)")
                                        .font(.system(size: 13.5, weight: .medium))
                                        .foregroundColor(AppTheme.roseAccent)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        } else {
                            MysticalCardContainer(borderColor: AppTheme.antiqueGold.opacity(0.35)) {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("解讀回顧")
                                        .font(.system(size: 14, weight: .bold, design: .serif))
                                        .foregroundColor(AppTheme.espressoInk)
                                    Text(record.summaryText)
                                        .font(.system(size: 14.5))
                                        .foregroundColor(AppTheme.espressoInk)
                                        .lineSpacing(5)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("占卜詳情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .foregroundColor(AppTheme.espressoInk)
                }
            }
            .sheet(item: $zoomedCard) { card in
                TarotCardZoomSheet(drawn: card)
            }
        }
    }
}
