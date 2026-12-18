import SwiftUI

struct CardFanPickerView: View {
    let deckCount: Int
    let maxSelection: Int
    @Binding var selectedIndices: [Int]
    let isShuffling: Bool
    let onSelectionChanged: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text("閉上眼深呼吸，憑直覺點選 \(maxSelection) 張牌")
                    .font(.system(size: 13.5, weight: .medium, design: .rounded))
                    .foregroundColor(AppTheme.espressoInk)
                Spacer()
                Text("\(selectedIndices.count) / \(maxSelection)")
                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    .foregroundColor(AppTheme.lavenderAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(AppTheme.lavenderTint))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: -28) {
                    ForEach(0..<deckCount, id: \.self) { index in
                        let isSelected = selectedIndices.contains(index)
                        let selectionOrder = selectedIndices.firstIndex(of: index).map { $0 + 1 }
                        let wavePhase = Double(index % 9 - 4) // -4...4 呈現溫柔波浪弧度
                        let arcAngle = isShuffling ? Double((index % 3) - 1) * 7.5 : wavePhase * 1.4
                        let arcDrop = CGFloat(abs(wavePhase)) * 1.8

                        Button {
                            toggleSelection(index)
                        } label: {
                            ZStack(alignment: .top) {
                                TarotCardBackView(compact: true)
                                    .frame(width: 82, height: 123)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .stroke(AppTheme.lavenderAccent, lineWidth: isSelected ? 2.4 : 0)
                                    )
                                    .shadow(
                                        color: isSelected
                                            ? AppTheme.lavenderAccent.opacity(0.32)
                                            : AppTheme.espressoInk.opacity(0.08),
                                        radius: isSelected ? 10 : 4,
                                        y: isSelected ? 6 : 2
                                    )

                                if let order = selectionOrder {
                                    Text("\(order)")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                        .frame(width: 24, height: 24)
                                        .background(Circle().fill(AppTheme.lavenderAccent))
                                        .shadow(color: AppTheme.lavenderAccent.opacity(0.4), radius: 5)
                                        .offset(y: -11)
                                }
                            }
                            .offset(
                                y: isSelected
                                    ? -24
                                    : (isShuffling ? CGFloat((index % 2 == 0) ? -12 : 12) : arcDrop)
                            )
                            .rotationEffect(.degrees(isSelected ? 0 : arcAngle))
                            .scaleEffect(isSelected ? 1.07 : 1.0)
                            .animation(.spring(response: 0.34, dampingFraction: 0.72), value: isSelected)
                            .animation(.easeInOut(duration: 0.24), value: isShuffling)
                        }
                        .buttonStyle(.plain)
                        .zIndex(isSelected ? 20 : Double(index) * 0.01)
                    }
                }
                .padding(.horizontal, 26)
                .padding(.top, 30)
                .padding(.bottom, 16)
            }

            Text("左右滑動弧形牌陣，瀏覽 \(deckCount) 張完整韋特塔羅牌")
                .font(.system(size: 12))
                .foregroundColor(AppTheme.textSecondary)
        }
    }

    private func toggleSelection(_ index: Int) {
        if let existing = selectedIndices.firstIndex(of: index) {
            selectedIndices.remove(at: existing)
            HapticManager.lightTap()
            SoundEffectManager.shared.playTick()
            onSelectionChanged()
        } else if selectedIndices.count < maxSelection {
            selectedIndices.append(index)
            HapticManager.mediumImpact()
            SoundEffectManager.shared.playTick()
            onSelectionChanged()
        }
    }
}
