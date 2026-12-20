import SwiftUI

struct CountdownRingView: View {
    @Environment(\.colorScheme) private var colorScheme
    let remainingSeconds: Int
    let period: Int
    var size: CGFloat = 42
    var lineWidth: CGFloat = 3.5

    private var progress: Double {
        guard period > 0 else { return 0 }
        return min(max(Double(remainingSeconds) / Double(period), 0), 1)
    }

    private var ringColor: Color {
        if remainingSeconds <= 5 {
            return .red
        }
        return MonoTheme.accent(for: colorScheme)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.14), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    ringColor,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.35), value: progress)

            Text("\(remainingSeconds)s")
                .font(.system(size: size * 0.27, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(remainingSeconds <= 5 ? .red : .primary)
        }
        .frame(width: size, height: size)
    }
}
