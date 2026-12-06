#if DEBUG
import SwiftUI

/// Every widget layout at its real size, for design review. Launch with `-widgets`.
struct WidgetGallery: View {
    private let entry = StepsEntry(date: .now, snapshot: .sample, goal: 10_000)
    /// An early-morning count, to check the dial when almost nothing is lit.
    private var low: StepsEntry {
        var snapshot = Snapshot.sample
        snapshot.steps = 544
        return StepsEntry(date: .now, snapshot: snapshot, goal: 10_000)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 12) {
                    RectangularSteps(entry: entry).frame(width: 150, height: 72)
                    CircularGauge(entry: entry).frame(width: 72, height: 72)
                    CircularGauge(entry: low).frame(width: 72, height: 72)
                    CircularRing(entry: entry).frame(width: 72, height: 72)
                }
                .padding(16)
                .background(Color(hex: 0x1B1718), in: .rect(cornerRadius: 24))
                tile(SmallGauge(entry: entry), width: 158, height: 158).environment(\.colorScheme, .dark)
                HStack(spacing: 16) {
                    tile(SmallGauge(entry: entry), width: 158, height: 158)
                    tile(SmallNumber(entry: entry), width: 158, height: 158)
                }
                tile(MediumSteps(entry: entry), width: 338, height: 158)
                tile(LargeSteps(entry: entry), width: 338, height: 354)
            }
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
        }
        .background(Color(hex: 0xECEAE5))
    }

    private func tile(_ content: some View, width: CGFloat, height: CGFloat) -> some View {
        content
            .foregroundStyle(Palette.ink)
            .padding(16)
            .frame(width: width, height: height)
            .background(Palette.card, in: .rect(cornerRadius: 24))
    }
}
#endif
