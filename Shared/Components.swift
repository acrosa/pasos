import SwiftUI

/// The segmented half-arc: rounded bars fanned around a pivot, lit left to
/// right as the day's steps approach the goal.
struct StepGauge: View, Animatable {
    var progress: Double
    var count = 17
    var radius: CGFloat = 144
    var bar = CGSize(width: 12, height: 40)
    /// Degrees either side of straight up.
    var sweep: Double = 78
    /// Distance from the top of the view to the outer end of the top bar.
    var top: CGFloat = 16
    var track: Color = Palette.track
    /// Set to draw lit bars in one colour (Lock Screen) instead of the warm ramp.
    var tint: Color?

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { context, size in
            // Any steps at all light the first bar, so the dial never reads as empty.
            let lit = progress > 0 ? min(count, max(1, Int((progress * Double(count)).rounded()))) : 0
            for index in 0..<count {
                let t = Double(index) / Double(max(count - 1, 1))
                var layer = context
                layer.translateBy(x: size.width / 2, y: top + radius)
                layer.rotate(by: .degrees(-sweep + 2 * sweep * t))
                let rect = CGRect(x: -bar.width / 2, y: -radius, width: bar.width, height: bar.height)
                let color = index < lit ? (tint ?? Palette.warm(t)) : track
                layer.fill(Path(roundedRect: rect, cornerRadius: bar.width / 2), with: .color(color))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Seven bars against a dashed goal line. Past days are dotted; today is solid.
struct WeekBars: View {
    var days: [DayTotal]
    var goal: Int
    var height: CGFloat = 128
    /// Bar height that equals the goal.
    var goalAt: CGFloat = 104
    var spacing: CGFloat = 12
    var corner: CGFloat = 8
    var knob = true
    /// A past day picked in the app; its dots are drawn in ink.
    var selected: Date?

    var body: some View {
        HStack(alignment: .bottom, spacing: spacing) {
            ForEach(days) { day in
                bar(day)
                    .frame(maxWidth: .infinity)
                    .frame(height: barHeight(day))
            }
        }
        .frame(height: height, alignment: .bottom)
        .background(alignment: .bottom) {
            HLine()
                .stroke(Palette.dot, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .frame(height: 1)
                .offset(y: -goalAt)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func bar(_ day: DayTotal) -> some View {
        if day.id == days.last?.id {
            RoundedRectangle(cornerRadius: corner)
                .fill(Palette.today)
                .overlay(alignment: .top) {
                    if knob {
                        Circle()
                            .fill(Palette.lilac)
                            .stroke(Palette.card, lineWidth: 4)
                            .frame(width: 16, height: 16)
                            .padding(.top, 8)
                    }
                }
        } else {
            DotFill(color: day.date == selected ? Palette.ink : day.steps >= goal ? Palette.orange : Palette.dot)
                .clipShape(.rect(cornerRadius: corner))
        }
    }

    private func barHeight(_ day: DayTotal) -> CGFloat {
        let raw = CGFloat(day.steps) / CGFloat(max(goal, 1)) * goalAt
        let minimum: CGFloat = knob && day.id == days.last?.id ? 32 : 8
        return min(height, max(minimum, (raw / 8).rounded() * 8))
    }
}

/// Single-letter weekday labels that line up under `WeekBars`.
struct WeekLabels: View {
    var days: [DayTotal]
    var spacing: CGFloat = 12
    /// The emphasised day; today when nil.
    var selected: Date?

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(days) { day in
                Text(day.date, format: .dateTime.weekday(.narrow))
                    .type(11, .semibold, line: 16, tracking: 0.6)
                    .foregroundStyle(day.date == (selected ?? days.last?.date) ? Palette.ink : Palette.gray)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Ten segments that fill with the warm ramp.
struct Pills: View {
    var progress: Double
    var height: CGFloat = 8
    var track: Color = Palette.track
    var tint: Color?

    var body: some View {
        let lit = min(10, Int((max(progress, 0) * 10).rounded()))
        HStack(spacing: 3) {
            ForEach(0..<10, id: \.self) { index in
                Capsule()
                    .fill(index < lit ? (tint ?? Palette.warm(Double(index) / 9)) : track)
                    .frame(height: height)
            }
        }
        .accessibilityHidden(true)
    }
}

/// A grid of dots on the 8 pt rhythm.
struct DotFill: View {
    var color: Color

    var body: some View {
        Canvas { context, size in
            let inset = (size.width.truncatingRemainder(dividingBy: 8)) / 2 + 4
            var y: CGFloat = 4
            while y < size.height {
                var x = inset
                while x < size.width {
                    context.fill(Path(ellipseIn: CGRect(x: x - 1.5, y: y - 1.5, width: 3, height: 3)), with: .color(color))
                    x += 8
                }
                y += 8
            }
        }
    }
}

struct HLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

/// The Pasos mark: a shoe print in two solid shapes, forefoot and heel.
struct Footprint: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 100, sy = rect.height / 240
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var path = Path()
        path.move(to: p(50, 6))
        path.addCurve(to: p(90, 62), control1: p(76, 6), control2: p(92, 30))
        path.addCurve(to: p(76, 132), control1: p(88, 92), control2: p(78, 112))
        path.addCurve(to: p(50, 150), control1: p(75, 143), control2: p(67, 150))
        path.addCurve(to: p(25, 131), control1: p(33, 150), control2: p(26, 143))
        path.addCurve(to: p(9, 60), control1: p(23, 110), control2: p(10, 92))
        path.addCurve(to: p(50, 6), control1: p(8, 28), control2: p(26, 6))
        path.closeSubpath()
        path.move(to: p(31, 168))
        path.addLine(to: p(70, 168))
        path.addCurve(to: p(81, 180), control1: p(77, 168), control2: p(81, 172))
        path.addCurve(to: p(50, 234), control1: p(81, 212), control2: p(68, 234))
        path.addCurve(to: p(20, 180), control1: p(33, 234), control2: p(20, 212))
        path.addCurve(to: p(31, 168), control1: p(20, 172), control2: p(24, 168))
        path.closeSubpath()
        return path
    }
}
