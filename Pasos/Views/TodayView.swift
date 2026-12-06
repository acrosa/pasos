import MapKit
import SwiftUI

struct TodayView: View {
    @Environment(StepsModel.self) private var model
    @Namespace private var zoom
    @State private var showGoal = ProcessInfo.processInfo.arguments.contains("-goal")
    @State private var path: [Date] = []

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 16) {
                    TodayHeader(showGoal: $showGoal)
                        .padding(.bottom, 8)
                    GaugeCard(snapshot: model.snapshot, goal: model.goal)
                    HoursCard(hours: model.snapshot.hours)
                    WeekCard(snapshot: model.snapshot, goal: model.goal)
                    if let route = model.route {
                        NavigationLink(value: route.start) {
                            PathCard(route: route)
                        }
                        .buttonStyle(.plain)
                        .matchedTransitionSource(id: "path", in: zoom)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(ProcessInfo.processInfo.arguments.contains("-bottom") ? .bottom : .top)
            .background(Palette.ground)
            .foregroundStyle(Palette.ink)
            .refreshable { await model.refresh() }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Date.self) { _ in
                if let route = model.route {
                    PathView(route: route)
                        .navigationTransition(.zoom(sourceID: "path", in: zoom))
                }
            }
        }
        .sheet(isPresented: $showGoal) {
            GoalView(goal: $model.goal)
                .presentationDetents([.height(552)])
                .presentationCornerRadius(32)
                .presentationBackground(Palette.ground)
        }
        .task {
            await model.refresh()
            // `-path` opens straight onto the route (screenshots).
            if ProcessInfo.processInfo.arguments.contains("-path"), let route = model.route { path = [route.start] }
        }
    }
}

private struct TodayHeader: View {
    @Binding var showGoal: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Today")
                    .type(20, .semibold, line: 24, tracking: -0.2)
                    .accessibilityAddTraits(.isHeader)
                Text(Date.now, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                    .type(15, line: 24)
                    .foregroundStyle(Palette.gray)
            }
            Spacer()
            Button {
                showGoal = true
            } label: {
                Image(systemName: "target")
                    .font(.system(size: 20))
                    .frame(width: 48, height: 48)
                    .background(Palette.card, in: .circle)
            }
            .accessibilityLabel("Daily goal")
        }
        .frame(height: 48)
        .padding(.horizontal, 24)
    }
}

private struct GaugeCard: View {
    var snapshot: Snapshot
    var goal: Int
    @State private var shown = 0.0

    private var progress: Double { Double(snapshot.steps) / Double(max(goal, 1)) }

    var body: some View {
        VStack(spacing: 24) {
            ZStack(alignment: .top) {
                StepGauge(progress: shown)
                VStack(spacing: 8) {
                    Text(Fmt.steps(snapshot.steps))
                        .type(56, .semibold, line: 56, tracking: -2)
                        .contentTransition(.numericText(value: Double(snapshot.steps)))
                    Text("of \(Fmt.steps(goal))")
                        .type(15, line: 24)
                        .foregroundStyle(Palette.gray)
                }
                .padding(.top, 104)
            }
            .frame(height: 192)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(snapshot.steps) of \(goal) steps")

            HStack(alignment: .top, spacing: 8) {
                Stat(value: Fmt.distance(snapshot.meters), unit: Fmt.distanceUnit, symbol: "point.topleft.down.to.point.bottomright.curvepath")
                Stat(value: Int(snapshot.kcal.rounded()).formatted(), unit: "kcal", symbol: "flame")
                if let bpm = snapshot.bpm {
                    Stat(value: "\(bpm)", unit: "bpm", symbol: "heart")
                } else {
                    Color.clear.frame(maxWidth: .infinity).frame(height: 56)
                }
            }
        }
        .card()
        .onAppear { withAnimation(.smooth(duration: 0.9)) { shown = progress } }
        .onChange(of: progress) { _, new in
            withAnimation(.smooth(duration: 0.6)) { shown = new }
        }
        .animation(.smooth, value: snapshot.steps)
    }
}

/// An icon over a value and its unit; the icon is the label.
private struct Stat: View {
    var value: String
    var unit: String
    var symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(systemName: symbol)
                .font(.system(size: 17))
                .foregroundStyle(Palette.gray)
                .frame(width: 24, height: 24, alignment: .leading)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).type(24, .semibold, line: 32, tracking: -0.4)
                Text(unit).type(13, .medium, line: 16).foregroundStyle(Palette.gray)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(unit)")
    }
}

/// A value over a one-word caption.
private struct Figure: View {
    var value: String
    var caption: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).type(24, .semibold, line: 32, tracking: -0.4)
            Text(caption).type(13, .medium, line: 16).foregroundStyle(Palette.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct HoursCard: View {
    var hours: [Int]

    var body: some View {
        let peak = max(hours.max() ?? 0, 1)
        let current = Calendar.current.component(.hour, from: .now)
        VStack(spacing: 8) {
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(hours.enumerated()), id: \.offset) { hour, steps in
                    let active = steps > 0 && hour <= current
                    RoundedRectangle(cornerRadius: 3)
                        .fill(active ? Palette.ink : Palette.track)
                        .frame(height: active ? max(4, (CGFloat(steps) / CGFloat(peak) * 48 / 4).rounded() * 4) : 4)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 48, alignment: .bottom)

            HStack {
                ForEach([0, 6, 12, 18, 24], id: \.self) { mark in
                    Text("\(mark)")
                        .type(11, .semibold, line: 16, tracking: 0.6)
                        .foregroundStyle(Palette.gray)
                    if mark != 24 { Spacer(minLength: 0) }
                }
            }
        }
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Steps by hour")
    }
}

private struct WeekCard: View {
    var snapshot: Snapshot
    var goal: Int

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                WeekBars(days: snapshot.week, goal: goal)
                WeekLabels(days: snapshot.week)
            }
            HStack(alignment: .top, spacing: 8) {
                Figure(value: Fmt.steps(snapshot.average), caption: "average")
                Figure(value: Fmt.steps(snapshot.best), caption: "best")
                Figure(value: "\(snapshot.goalsMet(goal))/7", caption: "goals met")
            }
        }
        .card()
    }
}

private struct PathCard: View {
    var route: WalkRoute

    var body: some View {
        RouteMap(route: route)
            .allowsHitTesting(false)
            .frame(height: 224)
            .overlay(alignment: .topLeading) {
                HStack(spacing: 6) {
                    Text("\(Fmt.distance(route.meters)) \(Fmt.distanceUnit)").type(13, .semibold, line: 32)
                    Text("\(route.minutes) min")
                        .type(13, .medium, line: 32)
                        .foregroundStyle(Palette.gray)
                    if !route.isToday {
                        Text(route.start, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                            .type(13, .medium, line: 32)
                            .foregroundStyle(Palette.gray)
                    }
                }
                .padding(.horizontal, 12)
                .background(Palette.card, in: .capsule)
                .padding(.leading, 24)
                .padding(.top, 16)
            }
            .clipShape(.rect(cornerRadius: 28))
            .shadow(color: .black.opacity(0.05), radius: 12, y: 8)
            .contentShape(.rect(cornerRadius: 28))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Latest path")
            .accessibilityAddTraits(.isButton)
    }
}

/// A still, tilted 3D Apple map of the route: the preview that opens `PathView`.
struct RouteMap: View {
    var route: WalkRoute

    var body: some View {
        Map(initialPosition: .camera(route.camera(heading: 336, pitch: 58, fit: 1.7)), interactionModes: []) {
            RouteLine(points: route.points, lineWidth: 4)
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
        .id(route.start)
    }
}

extension WalkRoute {
    /// A camera centred on the route. `fit` scales how far back it sits
    /// relative to the route's diagonal.
    func camera(heading: Double, pitch: Double, fit: Double = 4.0) -> MapCamera {
        let lats = points.map(\.latitude), lons = points.map(\.longitude)
        let minLat = lats.min() ?? 0, maxLat = lats.max() ?? 0
        let minLon = lons.min() ?? 0, maxLon = lons.max() ?? 0
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
        let diagonal = CLLocation(latitude: minLat, longitude: minLon).distance(from: CLLocation(latitude: maxLat, longitude: maxLon))
        return MapCamera(centerCoordinate: center, distance: max(diagonal * fit, 800), heading: heading, pitch: pitch)
    }
}

/// The route as a white-cased gradient line with a start dot.
struct RouteLine: MapContent {
    var points: [Coordinate]
    var lineWidth: CGFloat

    var body: some MapContent {
        let line = points.map(\.location)
        MapPolyline(coordinates: line)
            .stroke(.white, style: StrokeStyle(lineWidth: lineWidth * 2.2, lineCap: .round, lineJoin: .round))
        MapPolyline(coordinates: line)
            .stroke(Palette.route, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
        if let first = line.first {
            Annotation("", coordinate: first, anchor: .center) {
                Circle()
                    .fill(Palette.lilac)
                    .stroke(.white, lineWidth: 3)
                    .frame(width: 14, height: 14)
            }
        }
    }
}
