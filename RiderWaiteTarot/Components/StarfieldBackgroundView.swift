import SwiftUI

/// 復刻 @sala_tarot 貼文背景：溫潤奶油紙張底色＋右上與左下細緻同心弧線波紋＋柔和粉彩微光
struct StarfieldBackgroundView: View {
    enum Mode {
        case tarot
        case angel
    }

    var mode: Mode = .tarot

    var body: some View {
        ZStack {
            if mode == .tarot {
                AppTheme.tarotBackgroundGradient
            } else {
                AppTheme.angelBackgroundGradient
            }

            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height

                ZStack {
                    // 柔和粉彩水彩暈染（呼應「心語🪔」與「星座小知識」精選動態）
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    (mode == .tarot ? AppTheme.lavenderTint : AppTheme.roseTint).opacity(0.85),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 10,
                                endRadius: w * 0.68
                            )
                        )
                        .frame(width: w * 1.0, height: w * 1.0)
                        .position(x: w * 0.88, y: h * 0.14)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    (mode == .tarot ? AppTheme.sageTint : AppTheme.warmYellowTint).opacity(0.65),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 10,
                                endRadius: w * 0.62
                            )
                        )
                        .frame(width: w * 0.9, height: w * 0.9)
                        .position(x: w * 0.12, y: h * 0.82)

                    // 右上角同心線條弧紋（@sala_tarot 經典置頂卡片裝飾）
                    ForEach(0..<7, id: \.self) { i in
                        Circle()
                            .stroke(AppTheme.subtleLine.opacity(0.55), lineWidth: 0.9)
                            .frame(width: CGFloat(90 + i * 24), height: CGFloat(90 + i * 24))
                            .position(x: w + 10, y: 20)
                    }

                    // 左下角同心線條弧紋
                    ForEach(0..<6, id: \.self) { i in
                        Circle()
                            .stroke(AppTheme.subtleLine.opacity(0.45), lineWidth: 0.9)
                            .frame(width: CGFloat(100 + i * 26), height: CGFloat(100 + i * 26))
                            .position(x: -10, y: h - 30)
                    }
                }
            }
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}
