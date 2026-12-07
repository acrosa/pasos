import SwiftUI
import WidgetKit

@main
struct PasosWidgetBundle: WidgetBundle {
    var body: some Widget {
        StepsWidget()
        NumberWidget()
    }
}

struct StepsProvider: TimelineProvider {
    func placeholder(in context: Context) -> StepsEntry {
        StepsEntry(date: .now, snapshot: .sample, goal: 10_000)
    }

    func getSnapshot(in context: Context, completion: @escaping (StepsEntry) -> Void) {
        if context.isPreview {
            completion(StepsEntry(date: .now, snapshot: Store.load()?.rolled() ?? .sample, goal: Store.goal))
            return
        }
        Task { completion(await Self.load()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StepsEntry>) -> Void) {
        Task {
            let entry = await Self.load()
            completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(15 * 60))))
        }
    }

    /// Health is the only source of truth, so the widget always matches the
    /// app and the Health app. While the phone is locked Health cannot be
    /// read: then the last Health reading is shown, plus only the steps the
    /// iPhone has counted since that reading. The estimate is never saved.
    private static func load() async -> StepsEntry {
        if let fresh = await withTimeout(seconds: 8, { try? await HealthService.shared.snapshot() }) {
            Store.save(fresh)
            return StepsEntry(date: .now, snapshot: fresh, goal: Store.goal)
        }

        var snapshot = (Store.load() ?? .empty()).rolled()
        let since = max(Store.savedAt ?? snapshot.date, snapshot.date)
        if let counted = await withTimeout(seconds: 4, { await Pedometer.steps(since: since) }) {
            snapshot.steps += counted.steps
            snapshot.meters += counted.meters
        }
        if let today = snapshot.week.indices.last {
            snapshot.week[today].steps = snapshot.steps
        }
        return StepsEntry(date: .now, snapshot: snapshot, goal: Store.goal)
    }
}

private func withTimeout<T: Sendable>(seconds: Double, _ work: @escaping @Sendable () async -> T?) async -> T? {
    await withTaskGroup(of: T?.self) { group in
        group.addTask { await work() }
        group.addTask {
            try? await Task.sleep(for: .seconds(seconds))
            return nil
        }
        let first = await group.next() ?? nil
        group.cancelAll()
        return first
    }
}

// MARK: Widgets

struct StepsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PasosSteps", provider: StepsProvider()) { entry in
            StepsWidgetView(entry: entry)
                .containerBackground(Palette.card, for: .widget)
        }
        .configurationDisplayName("Steps")
        .description("Today's steps against your goal.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct NumberWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PasosNumber", provider: StepsProvider()) { entry in
            NumberWidgetView(entry: entry)
                .containerBackground(Palette.card, for: .widget)
        }
        .configurationDisplayName("Step count")
        .description("Just the number.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

struct StepsWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: StepsEntry

    var body: some View {
        Group {
            switch family {
            case .systemMedium: MediumSteps(entry: entry)
            case .systemLarge: LargeSteps(entry: entry)
            case .accessoryCircular: CircularGauge(entry: entry)
            case .accessoryRectangular: RectangularSteps(entry: entry)
            case .accessoryInline:
                Label("\(Fmt.steps(entry.snapshot.steps)) · \(Fmt.distance(entry.snapshot.meters)) \(Fmt.distanceUnit)", systemImage: "shoeprints.fill")
            default: SmallGauge(entry: entry)
            }
        }
        .foregroundStyle(Palette.ink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.snapshot.steps) of \(entry.goal) steps")
    }
}

struct NumberWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: StepsEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: CircularRing(entry: entry)
            default: SmallNumber(entry: entry)
            }
        }
        .foregroundStyle(Palette.ink)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(entry.snapshot.steps) of \(entry.goal) steps")
    }
}
