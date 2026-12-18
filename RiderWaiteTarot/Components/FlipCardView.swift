import SwiftUI

struct FlipCardView<Back: View, Front: View>: View {
    let isFlipped: Bool
    @ViewBuilder let back: Back
    @ViewBuilder let front: Front

    var body: some View {
        ZStack {
            back
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.6)

            front
                .opacity(isFlipped ? 1 : 0)
                .rotation3DEffect(.degrees(isFlipped ? 0 : -180), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        }
        .animation(.spring(response: 0.72, dampingFraction: 0.78), value: isFlipped)
    }
}
