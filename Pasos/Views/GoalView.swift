import SwiftUI

/// The app's only setting: the daily step goal.
struct GoalView: View {
    @Binding var goal: Int
    @Environment(\.dismiss) private var dismiss

    private let presets = [5000, 7500, 10000, 12500]

    var body: some View {
        VStack(spacing: 24) {
            Text("Daily goal")
                .type(20, .semibold, line: 24, tracking: -0.2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 24) {
                ZStack(alignment: .top) {
                    StepGauge(progress: Double(goal) / 15000)
                        .animation(.smooth, value: goal)
                    VStack(spacing: 8) {
                        Text(Fmt.steps(goal))
                            .type(Fmt.gaugeSize(goal), .semibold, line: 56, tracking: -2)
                            .contentTransition(.numericText(value: Double(goal)))
                        Text("\(Fmt.distance(Double(goal) * 0.723)) \(Fmt.distanceUnit) · \(goal / 105) min")
                            .type(15, line: 24)
                            .foregroundStyle(Palette.gray)
                    }
                    .padding(.top, 104)
                }
                .frame(height: 192)

                HStack(spacing: 8) {
                    step("minus", label: "Less", by: -500)
                    step("plus", label: "More", by: 500)
                }

                HStack(spacing: 8) {
                    ForEach(presets, id: \.self) { preset in
                        Button {
                            withAnimation(.smooth) { goal = preset }
                        } label: {
                            Text(Fmt.steps(preset))
                                .type(15, .semibold, line: 48)
                                .frame(maxWidth: .infinity)
                                .foregroundStyle(preset == goal ? Palette.card : Palette.ink)
                                .background(preset == goal ? Palette.ink : Palette.subtle, in: .rect(cornerRadius: 16))
                        }
                    }
                }
            }
            .card()

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .type(17, .semibold, line: 56)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Palette.card)
                    .background(Palette.ink, in: .rect(cornerRadius: 16))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 32)
        .frame(maxHeight: .infinity, alignment: .top)
        .foregroundStyle(Palette.ink)
        .sensoryFeedback(.selection, trigger: goal)
    }

    private func step(_ symbol: String, label: LocalizedStringKey, by delta: Int) -> some View {
        Button {
            withAnimation(.smooth) { goal = min(30000, max(1000, goal + delta)) }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(Palette.subtle, in: .rect(cornerRadius: 16))
        }
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }
}
