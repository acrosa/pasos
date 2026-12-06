import SwiftUI
import WidgetKit

// The widget layouts, kept apart from the widget configuration so the app's
// debug gallery (`-widgets`) can render them too.

struct StepsEntry: TimelineEntry {
    let date: Date
    let snapshot: Snapshot
    let goal: Int

    var progress: Double { Double(snapshot.steps) / Double(max(goal, 1)) }
}

// MARK: Home Screen

struct SmallGauge: View {
    var entry: StepsEntry

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                StepGauge(progress: entry.progress, count: 11, radius: 64, bar: CGSize(width: 7, height: 18), top: 0)
                VStack(spacing: 4) {
                    Text(Fmt.steps(entry.snapshot.steps))
                        .type(28, .semibold, line: 32, tracking: -1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 20)
                    Text("of \(Fmt.steps(entry.goal))").type(12, .medium, line: 16).foregroundStyle(Palette.gray)
                }
                .padding(.top, 44)
            }
            .frame(height: 96)
            Spacer(minLength: 0)
            HStack {
                Pair(value: Fmt.distance(entry.snapshot.meters), unit: Fmt.distanceUnit)
                Spacer(minLength: 0)
                Pair(value: Int(entry.snapshot.kcal.rounded()).formatted(), unit: "kcal")
            }
        }
    }
}

struct SmallNumber: View {
    var entry: StepsEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Footprint().fill(Palette.mark).frame(width: 14, height: 32).rotationEffect(.degrees(14))
                Spacer()
                Text(entry.progress, format: .percent.precision(.fractionLength(0)))
                    .type(13, .semibold, line: 16)
                    .foregroundStyle(Palette.gray)
            }
            Spacer(minLength: 0)
            Text(Fmt.steps(entry.snapshot.steps))
                .type(40, .semibold, line: 40, tracking: -1.4)
                .minimumScaleFactor(0.7)
            Pills(progress: entry.progress).padding(.top, 12)
        }
    }
}

struct MediumSteps: View {
    var entry: StepsEntry

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                Footprint().fill(Palette.mark).frame(width: 14, height: 32).rotationEffect(.degrees(14))
                Spacer(minLength: 0)
                Text(Fmt.steps(entry.snapshot.steps))
                    .type(40, .semibold, line: 40, tracking: -1.4)
                    .minimumScaleFactor(0.7)
                Text("\(Fmt.distance(entry.snapshot.meters)) \(Fmt.distanceUnit) · \(Int(entry.snapshot.kcal.rounded())) kcal")
                    .type(12, .medium, line: 16)
                    .foregroundStyle(Palette.gray)
                    .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 4) {
                WeekBars(days: entry.snapshot.week, goal: entry.goal, height: 104, goalAt: 80, spacing: 6, corner: 5, knob: false)
                WeekLabels(days: entry.snapshot.week, spacing: 6)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct LargeSteps: View {
    var entry: StepsEntry

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                StepGauge(progress: entry.progress, radius: 128, bar: CGSize(width: 10, height: 34), top: 8)
                VStack(spacing: 8) {
                    Text(Fmt.steps(entry.snapshot.steps)).type(48, .semibold, line: 48, tracking: -1.8)
                    Text("of \(Fmt.steps(entry.goal))").type(13, .medium, line: 16).foregroundStyle(Palette.gray)
                }
                .padding(.top, 88)
            }
            .frame(height: 164)
            Spacer(minLength: 0)
            HStack {
                Pair(value: Fmt.distance(entry.snapshot.meters), unit: Fmt.distanceUnit, size: 20)
                Spacer(minLength: 0)
                Pair(value: Int(entry.snapshot.kcal.rounded()).formatted(), unit: "kcal", size: 20)
                if let bpm = entry.snapshot.bpm {
                    Spacer(minLength: 0)
                    Pair(value: "\(bpm)", unit: "bpm", size: 20)
                }
            }
            Spacer(minLength: 0)
            VStack(spacing: 4) {
                WeekBars(days: entry.snapshot.week, goal: entry.goal, height: 72, goalAt: 56, spacing: 10, corner: 6, knob: false)
                WeekLabels(days: entry.snapshot.week, spacing: 10)
            }
        }
    }
}

struct Pair: View {
    var value: String
    var unit: String
    var size: CGFloat = 13

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(value).type(size, .semibold, line: size > 13 ? 24 : 16)
            Text(unit).type(12, .medium, line: 16).foregroundStyle(Palette.gray)
        }
    }
}

// MARK: Lock Screen

struct CircularGauge: View {
    var entry: StepsEntry

    var body: some View {
        GeometryReader { proxy in
            let r = min(proxy.size.width, proxy.size.height) / 2
            ZStack {
                StepGauge(
                    progress: min(entry.progress, 1), count: 13, radius: r - 1,
                    bar: CGSize(width: 4.5, height: 9), sweep: 128, top: 1,
                    track: .white.opacity(0.4), tint: .white
                )
                Text(Fmt.short(entry.snapshot.steps))
                    .type(21, .semibold, line: 24, tracking: -0.6)
                    .minimumScaleFactor(0.6)
                    .frame(width: (r - 13) * 2)
                    .widgetAccentable()
            }
        }
        .foregroundStyle(.white)
    }
}

struct CircularRing: View {
    var entry: StepsEntry

    var body: some View {
        ZStack {
            Circle().stroke(.white.opacity(0.4), lineWidth: 6).padding(3)
            Circle()
                .trim(from: 0, to: min(max(entry.progress, 0.02), 1))
                .stroke(.white, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(3)
                .widgetAccentable()
            // At this size the two-shape mark reads as "!", so use the system shoe prints.
            Image(systemName: "shoeprints.fill").font(.system(size: 22))
        }
        .foregroundStyle(.white)
    }
}

struct RectangularSteps: View {
    var entry: StepsEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(Fmt.steps(entry.snapshot.steps)).type(24, .semibold, line: 24, tracking: -0.6)
                Spacer(minLength: 0)
                Text(entry.progress, format: .percent.precision(.fractionLength(0))).type(12, .semibold, line: 16)
            }
            Pills(progress: entry.progress, height: 6, track: .white.opacity(0.3), tint: .white)
            Text("\(Fmt.distance(entry.snapshot.meters)) \(Fmt.distanceUnit) · \(Int(entry.snapshot.kcal.rounded())) kcal")
                .type(12, .medium, line: 16)
        }
        .foregroundStyle(.white)
    }
}
