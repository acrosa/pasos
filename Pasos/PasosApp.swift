import GridKit
import SwiftUI
import WidgetKit

@main
struct PasosApp: App {
    @State private var model = StepsModel()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // The layout grid overlay (shake the device) is for development only.
            RootView()
                .environment(model)
                .gridKit(.enabled(activation: .shake))
                .task { GridDebug.phone() }
            #else
            RootView()
                .environment(model)
            #endif
        }
    }
}

struct RootView: View {
    @Environment(StepsModel.self) private var model
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-widgets") {
                WidgetGallery()
            } else if model.onboarded {
                TodayView()
            } else {
                HealthAccessView()
            }
            #else
            if model.onboarded {
                TodayView()
            } else {
                HealthAccessView()
            }
            #endif
        }
        // Refresh on launch and every time the app comes back to the front.
        .task {
            if model.onboarded { await model.refresh() }
        }
        .onChange(of: phase) { _, new in
            guard new == .active, model.onboarded else { return }
            Task { await model.refresh() }
        }
    }
}

@MainActor
@Observable
final class StepsModel {
    var snapshot: Snapshot
    var route: WalkRoute?
    var goal: Int {
        didSet {
            guard goal != oldValue else { return }
            Store.goal = goal
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    var onboarded: Bool

    /// Launch with `-demo` to show sample data without touching Health
    /// (simulator screenshots, design review).
    #if DEBUG
    private let demo = ProcessInfo.processInfo.arguments.contains("-demo")
    #else
    private let demo = false
    #endif

    init() {
        goal = Store.goal
        if demo {
            snapshot = .sample
            route = .sample
            onboarded = true
            return
        }
        snapshot = (Store.load() ?? .empty()).rolled()
        onboarded = Store.defaults.bool(forKey: "onboarded")
        if onboarded { observe() }
    }

    /// Asks for Health access, then for the step counter, and opens Today.
    func connect() async {
        try? await HealthService.shared.requestAccess()
        _ = await Pedometer.today()
        Store.defaults.set(true, forKey: "onboarded")
        onboarded = true
        observe()
        await refresh()
    }

    func refresh() async {
        guard !demo else { return }
        if let fresh = try? await HealthService.shared.snapshot() {
            snapshot = fresh
            Store.save(fresh)
        } else {
            snapshot = snapshot.rolled()
        }
        // Widgets first: the route lookup below can take a while.
        WidgetCenter.shared.reloadAllTimelines()
        route = await HealthService.shared.latestRoute()
    }

    private func observe() {
        HealthService.shared.observeSteps { [weak self] in
            await self?.refresh()
        }
    }
}

extension WalkRoute {
    /// A loop through a park, for demo mode.
    static let sample: WalkRoute = {
        let center = (lat: 37.7694, lon: -122.4862)
        let points = stride(from: 0.0, through: 2 * Double.pi, by: Double.pi / 60).map { a in
            Coordinate(
                latitude: center.lat + 0.0032 * sin(a) * (1 + 0.25 * sin(3 * a)),
                longitude: center.lon + 0.0075 * cos(a) * (1 + 0.18 * cos(2 * a))
            )
        }
        let start = Calendar.current.date(bySettingHour: 9, minute: 12, second: 0, of: .now) ?? .now
        return WalkRoute(start: start, end: start.addingTimeInterval(31 * 60), meters: 2400, steps: 3214, points: points)
    }()
}
