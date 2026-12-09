import MapKit
import SwiftUI

struct TodayView: View {
    @Environment(StepsModel.self) private var model
    @Environment(\.horizontalSizeClass) private var width
    @Namespace private var zoom
    @State private var showGoal = ProcessInfo.processInfo.arguments.contains("-goal")
    @State private var path: [Date] = []

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $path) {
            VerticalBars { vertical in
                GeometryReader { screen in
                    let landscape = screen.size.width > screen.size.height
                    if width == .regular, landscape, let route = model.route {
                        // iPad in landscape and the open iPhone Duo: the page
                        // on the left, the live 3D walk on the right.
                        Split {
                            MagazinePage(showGoal: $showGoal, showsGoalButton: !vertical, showsPath: false, screenWidth: screen.size.width, zoom: zoom)
                        } secondary: {
                            PathView(route: route, embedded: true)
                                .id(route.start)
                        }
                    } else if width == .regular {
                        // Portrait: the page alone, with the path at its foot.
                        MagazinePage(showGoal: $showGoal, showsGoalButton: !vertical, showsPath: true, screenWidth: screen.size.width, zoom: zoom)
                    } else {
                        StatsPane(showGoal: $showGoal, showsGoalButton: !vertical) {
                            if let route = model.route {
                                NavigationLink(value: route.start) {
                                    PathCard(route: route)
                                }
                                .buttonStyle(.plain)
                                .matchedTransitionSource(id: "path", in: zoom)
                            }
                        }
                    }
                }
                .background(Palette.ground)
                .foregroundStyle(Palette.ink)
                // Where the system stacks bars down the side (iPhone Duo), the
                // goal button joins them; elsewhere it sits in the header.
                .toolbar(vertical ? .visible : .hidden, for: .navigationBar)
                .toolbar {
                    if vertical {
                        ToolbarItem(placement: .primaryAction) {
                            Button("Daily goal", systemImage: "target") { showGoal = true }
                        }
                    }
                }
            }
            .navigationDestination(for: Date.self) { _ in
                if let route = model.route {
                    PathView(route: route)
                        .navigationTransition(.zoom(sourceID: "path", in: zoom))
                }
            }
        }
        .sheet(isPresented: $showGoal) {
            GoalView(goal: $model.goal)
                // On wide screens the sheet is sized to its content instead
                // of a wide page with a narrow column inside it.
                .frame(width: width == .regular ? 440 : nil, height: width == .regular ? 584 : nil)
                .presentationSizing(.fitted)
                .presentationDetents([.height(552)])
                .presentationCornerRadius(32)
                .presentationBackground(Palette.ground)
        }
        // The wide layout already shows the path, so leave the pushed one.
        .task {
            await model.refresh()
            // `-path` opens straight onto the route (screenshots).
            if ProcessInfo.processInfo.arguments.contains("-path"), let route = model.route { path = [route.start] }
        }
    }
}

/// Reports whether the system is stacking bars down the side of the display,
/// as it does on iPhone Duo.
struct VerticalBars<Content: View>: View {
    @ViewBuilder var content: (Bool) -> Content

    var body: some View {
        if #available(iOS 27.1, *) {
            Reader(content: content)
        } else {
            content(false)
        }
    }

    @available(iOS 27.1, *)
    private struct Reader: View {
        @Environment(\.toolbarVerticalEdge) private var edge
        var content: (Bool) -> Content

        var body: some View { content(edge != nil) }
    }
}

/// Two panes. Side by side when wide, stacked when tall, and on iPhone Duo
/// each pane keeps to its own side of the fold.
private struct Split<Primary: View, Secondary: View>: View {
    @ViewBuilder var primary: Primary
    @ViewBuilder var secondary: Secondary

    var body: some View {
        if #available(iOS 27.1, *) {
            ArrangementView {
                primary
            } secondary: {
                secondary
            }
            .arrangementViewStyle(.split)
        } else {
            GeometryReader { proxy in
                if proxy.size.width > proxy.size.height {
                    HStack(spacing: 0) {
                        primary.frame(width: min(440, proxy.size.width / 2))
                        secondary
                    }
                } else {
                    VStack(spacing: 0) {
                        primary.frame(height: proxy.size.height / 2)
                        secondary
                    }
                }
            }
        }
    }
}

/// The day's numbers. One column when narrow; with room, the gauge and the
/// week sit side by side.
private struct StatsPane<Footer: View>: View {
    @Environment(StepsModel.self) private var model
    @Binding var showGoal: Bool
    var showsGoalButton: Bool
    @ViewBuilder var footer: Footer

    var body: some View {
        GeometryReader { proxy in
            let roomy = proxy.size.width >= 680
            ScrollView {
                VStack(spacing: 16) {
                    TodayHeader(showGoal: $showGoal, showsGoalButton: showsGoalButton)
                        .padding(.bottom, 8)
                    if roomy {
                        HStack(spacing: 16) {
                            GaugeCard(snapshot: model.snapshot, goal: model.goal, fill: true)
                            WeekCard(snapshot: model.snapshot, goal: model.goal, fill: true)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        HoursCard(hours: model.snapshot.hours)
                    } else {
                        GaugeCard(snapshot: model.snapshot, goal: model.goal)
                        HoursCard(hours: model.snapshot.hours)
                        WeekCard(snapshot: model.snapshot, goal: model.goal)
                    }
                    footer
                }
                .frame(maxWidth: 960)
                .padding(.horizontal, roomy ? 24 : 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .refreshable { await model.refresh() }
            .defaultScrollAnchor(ProcessInfo.processInfo.arguments.contains("-bottom") ? .bottom : .top)
            .onAppear { GridDebug.phone() }
        }
    }
}

extension StatsPane where Footer == EmptyView {
    init(showGoal: Binding<Bool>, showsGoalButton: Bool) {
        self.init(showGoal: showGoal, showsGoalButton: showsGoalButton) { EmptyView() }
    }
}

private struct TodayHeader: View {
    @Binding var showGoal: Bool
    var showsGoalButton = true
    var inset: CGFloat = 24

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
            if showsGoalButton {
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
        }
        .frame(height: 48)
        .padding(.horizontal, inset)
    }
}

/// Wide screens: a single page set like a magazine, 704 pt wide at most, on
/// a 12-column grid with 16 pt gutters and an 8 pt baseline. No cards and no
/// rules: sections are set apart by white space alone. In a narrower pane the
/// same page holds, with the headline and gauge scaled to fit.
private struct MagazinePage: View {
    @Environment(StepsModel.self) private var model
    @Binding var showGoal: Bool
    var showsGoalButton = true
    /// False when the live map sits beside the page.
    var showsPath = true
    /// The full window width, so the debug grid can account for a second pane.
    var screenWidth: CGFloat
    var zoom: Namespace.ID

    private let gutter: CGFloat = 16

    var body: some View {
        GeometryReader { proxy in
            let pane = proxy.size.width
            let least: CGFloat = pane >= 700 ? 48 : pane >= 520 ? 40 : 24
            let margin = max(least, ((pane - 704) / 2).rounded())
            let page = pane - margin * 2
            let column = (page - gutter * 11) / 12
            // The headline and gauge shrink with the page; everything else reflows.
            let scale = min(1, page / 704)
            let headline = (120 * scale / 8).rounded() * 8
            let snapshot = model.snapshot
            ScrollView {
                VStack(alignment: .leading, spacing: 48) {
                    TodayHeader(showGoal: $showGoal, showsGoalButton: showsGoalButton, inset: 0)
                        .padding(.bottom, -16)

                    // Hero: the number, with the gauge as its illustration.
                    HStack(alignment: .bottom, spacing: gutter) {
                        VStack(alignment: .leading, spacing: 0) {
                            Kicker("Steps")
                            Text(Fmt.steps(snapshot.steps))
                                .type(headline, .semibold, line: headline, tracking: -headline / 24)
                                .contentTransition(.numericText(value: Double(snapshot.steps)))
                                .padding(.top, 8)
                            Text("of \(Fmt.steps(model.goal))")
                                .type(20, line: 32)
                                .foregroundStyle(Palette.gray)
                        }
                        .frame(width: span(7, column), alignment: .leading)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(snapshot.steps) of \(model.goal) steps")

                        ZStack(alignment: .top) {
                            StepGauge(
                                progress: progress, radius: 128 * scale,
                                bar: CGSize(width: max(7, 11 * scale), height: 36 * scale), top: 0
                            )
                            VStack(spacing: 0) {
                                Text(progress, format: .percent.precision(.fractionLength(0)))
                                    .type(scale < 0.8 ? 24 : 32, .semibold, line: scale < 0.8 ? 32 : 40, tracking: -0.8)
                                Text("of goal").type(13, .medium, line: 16).foregroundStyle(Palette.gray)
                            }
                            .padding(.top, 128 * scale - (scale < 0.8 ? 48 : 56))
                        }
                        // As wide as the arc itself, set against the right margin.
                        .frame(width: 128 * scale * 2 * 0.978 + max(7, 11 * scale), height: (128 * scale / 8).rounded(.up) * 8)
                        .frame(width: span(5, column), alignment: .trailing)
                        .accessibilityHidden(true)
                    }
                    .animation(.smooth, value: snapshot.steps)

                    HStack(alignment: .top, spacing: gutter) {
                        Stat(value: Fmt.distance(snapshot.meters), unit: Fmt.distanceUnit, symbol: "point.topleft.down.to.point.bottomright.curvepath")
                        Stat(value: Int(snapshot.kcal.rounded()).formatted(), unit: "kcal", symbol: "flame", align: .center)
                        if let bpm = snapshot.bpm {
                            Stat(value: "\(bpm)", unit: "bpm", symbol: "heart", align: .trailing)
                        } else {
                            Color.clear.frame(maxWidth: .infinity).frame(height: 48)
                        }
                    }

                    // The week, with its three figures as a sidebar set
                    // against the right margin.
                    HStack(alignment: .top, spacing: gutter) {
                        VStack(alignment: .leading, spacing: 16) {
                            Kicker("Last 7 days")
                            WeekCard(snapshot: snapshot, goal: model.goal, boxed: false)
                        }
                        .frame(width: span(7, column), alignment: .leading)

                        VStack(alignment: .trailing, spacing: 16) {
                            Kicker("This week")
                            Figure(value: Fmt.steps(snapshot.average), caption: "average", trailing: true)
                            Figure(value: Fmt.steps(snapshot.best), caption: "best", trailing: true)
                            Figure(value: "\(snapshot.goalsMet(model.goal))/7", caption: "goals met", trailing: true)
                        }
                        .frame(width: span(5, column), alignment: .trailing)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        Kicker("By hour")
                        HoursCard(hours: snapshot.hours, boxed: false, height: 64)
                    }

                    if showsPath, let route = model.route {
                        VStack(alignment: .leading, spacing: 16) {
                            Kicker("Latest path")
                            NavigationLink(value: route.start) {
                                PathCard(route: route, height: 400)
                            }
                            .buttonStyle(.plain)
                            .matchedTransitionSource(id: "path", in: zoom)
                        }
                    }
                }
                .padding(.horizontal, margin)
                .padding(.top, 8)
                .padding(.bottom, 48)
            }
            .scrollIndicators(.hidden)
            .refreshable { await model.refresh() }
            .defaultScrollAnchor(ProcessInfo.processInfo.arguments.contains("-bottom") ? .bottom : .top)
            .onChange(of: [margin, pane, screenWidth], initial: true) {
                GridDebug.page(leading: margin, trailing: margin + max(0, screenWidth - pane))
            }
        }
    }

    private var progress: Double { Double(model.snapshot.steps) / Double(max(model.goal, 1)) }

    /// The width of `count` columns and the gutters between them.
    private func span(_ count: CGFloat, _ column: CGFloat) -> CGFloat {
        column * count + gutter * (count - 1)
    }
}

/// A small label over a section, like a magazine's kicker.
private struct Kicker: View {
    var title: LocalizedStringKey

    init(_ title: LocalizedStringKey) { self.title = title }

    var body: some View {
        Text(title)
            .type(11, .semibold, line: 16, tracking: 0.8)
            .textCase(.uppercase)
            .foregroundStyle(Palette.gray)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Wraps a section in the white card, or leaves it flat on the page.
private struct Boxed: ViewModifier {
    var on: Bool
    var fill = false

    func body(content: Content) -> some View {
        if on { content.card(fill: fill) } else { content }
    }
}

private struct GaugeCard: View {
    var snapshot: Snapshot
    var goal: Int
    var fill = false
    @State private var shown = 0.0

    private var progress: Double { Double(snapshot.steps) / Double(max(goal, 1)) }

    var body: some View {
        VStack(spacing: 24) {
            ZStack(alignment: .top) {
                StepGauge(progress: shown)
                VStack(spacing: 8) {
                    Text(Fmt.steps(snapshot.steps))
                        .type(Fmt.gaugeSize(snapshot.steps), .semibold, line: 56, tracking: -2)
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
                    Color.clear.frame(maxWidth: .infinity).frame(height: 48)
                }
            }
        }
        .card(fill: fill)
        .onAppear { withAnimation(.smooth(duration: 0.9)) { shown = progress } }
        .onChange(of: progress) { _, new in
            withAnimation(.smooth(duration: 0.6)) { shown = new }
        }
        .animation(.smooth, value: snapshot.steps)
    }
}

/// An icon beside a value and its unit; the icon is the label.
private struct Stat: View {
    var value: String
    var unit: String
    var symbol: String
    /// Where the stat sits in its share of the row.
    var align: Alignment = .leading

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 17))
                .foregroundStyle(Palette.gray)
                .frame(width: 24, height: 32)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).type(24, .semibold, line: 32, tracking: -0.4)
                Text(unit).type(13, .medium, line: 16).foregroundStyle(Palette.gray)
            }
        }
        .frame(maxWidth: .infinity, alignment: align)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(value) \(unit)")
    }
}

/// A value over a one-word caption.
private struct Figure: View {
    var value: String
    var caption: LocalizedStringKey
    var trailing = false

    var body: some View {
        VStack(alignment: trailing ? .trailing : .leading, spacing: 0) {
            Text(value).type(24, .semibold, line: 32, tracking: -0.4)
            Text(caption).type(13, .medium, line: 16).foregroundStyle(Palette.gray)
        }
        .frame(maxWidth: .infinity, alignment: trailing ? .trailing : .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct HoursCard: View {
    var hours: [Int]
    var boxed = true
    var height: CGFloat = 48

    var body: some View {
        let peak = max(hours.max() ?? 0, 1)
        let current = Calendar.current.component(.hour, from: .now)
        VStack(spacing: 8) {
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(hours.enumerated()), id: \.offset) { hour, steps in
                    let active = steps > 0 && hour <= current
                    RoundedRectangle(cornerRadius: 3)
                        .fill(active ? Palette.ink : Palette.track)
                        .frame(height: active ? max(4, (CGFloat(steps) / CGFloat(peak) * height / 4).rounded() * 4) : 4)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: height, alignment: .bottom)

            HStack {
                ForEach([0, 6, 12, 18, 24], id: \.self) { mark in
                    Text("\(mark)")
                        .type(11, .semibold, line: 16, tracking: 0.6)
                        .foregroundStyle(Palette.gray)
                    if mark != 24 { Spacer(minLength: 0) }
                }
            }
        }
        .modifier(Boxed(on: boxed))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Steps by hour")
    }
}

private struct WeekCard: View {
    var snapshot: Snapshot
    var goal: Int
    var fill = false
    /// False on the iPad page: no card, and the figures sit beside the chart.
    var boxed = true
    /// The day whose total is called out above its bar; today when nil.
    @State private var picked: Date? = {
        // Debug: `-day 1` opens with that weekday picked.
        guard UserDefaults.standard.object(forKey: "day") != nil else { return nil }
        let i = UserDefaults.standard.integer(forKey: "day")
        return Snapshot.sample.week.indices.contains(i) ? Snapshot.sample.week[i].date : nil
    }()

    private var shown: Date? { picked ?? snapshot.week.last?.date }

    private var spoken: Text {
        guard let day = snapshot.week.first(where: { $0.date == shown }) else { return Text("") }
        return Text("\(day.date.formatted(.dateTime.weekday(.wide))), \(day.steps) steps")
    }

    /// Picks the day whose column is under `x`. Columns are 12 pt apart, so
    /// each one owns half the gap on either side.
    private func pick(at x: CGFloat, in width: CGFloat, toggles: Bool) {
        let days = snapshot.week
        guard !days.isEmpty, width > 0 else { return }
        let pitch = (width + 12) / CGFloat(days.count)
        let index = min(max(Int((x + 6) / pitch), 0), days.count - 1)
        let date = days[index].date
        let next: Date? = index == days.count - 1 || (toggles && date == picked) ? nil : date
        guard next != picked else { return }
        withAnimation(.snappy(duration: 0.2)) { picked = next }
    }

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                // The picked day's total, centred over its column.
                HStack(spacing: 12) {
                    ForEach(snapshot.week) { day in
                        Color.clear
                            .frame(maxWidth: .infinity)
                            .frame(height: 24)
                            .overlay(alignment: day.id == snapshot.week.first?.id ? .leading : day.id == snapshot.week.last?.id ? .trailing : .center) {
                                if day.date == shown {
                                    Text(Fmt.steps(day.steps))
                                        .type(13, .semibold, line: 24)
                                        .foregroundStyle(Palette.card)
                                        .padding(.horizontal, 8)
                                        .background(Palette.ink, in: .capsule)
                                        .fixedSize()
                                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                                }
                            }
                    }
                }
                .accessibilityHidden(true)
                WeekBars(days: snapshot.week, goal: goal, knob: false, selected: picked)
                WeekLabels(days: snapshot.week, selected: shown)
            }
            .overlay {
                // Tap a day or drag across the chart to read each day's total.
                GeometryReader { proxy in
                    Color.clear
                        .contentShape(.rect)
                        .onTapGesture(coordinateSpace: .local) { pick(at: $0.x, in: proxy.size.width, toggles: true) }
                        .gesture(ScrubGesture { pick(at: $0, in: proxy.size.width, toggles: false) })
                }
                .accessibilityElement()
                .accessibilityLabel("Last seven days")
                .accessibilityValue(spoken)
                .accessibilityAdjustableAction { direction in
                    let days = snapshot.week
                    guard let now = days.firstIndex(where: { $0.date == shown }) else { return }
                    let next = min(max(now + (direction == .increment ? 1 : -1), 0), days.count - 1)
                    picked = next == days.count - 1 ? nil : days[next].date
                }
            }
            .sensoryFeedback(.selection, trigger: picked)
            if boxed {
                HStack(alignment: .top, spacing: 8) {
                    Figure(value: Fmt.steps(snapshot.average), caption: "average")
                    Figure(value: Fmt.steps(snapshot.best), caption: "best")
                    Figure(value: "\(snapshot.goalsMet(goal))/7", caption: "goals met")
                }
            }
        }
        .modifier(Boxed(on: boxed, fill: fill))
    }
}

private struct PathCard: View {
    var route: WalkRoute
    var height: CGFloat = 224

    var body: some View {
        RouteMap(route: route)
            .allowsHitTesting(false)
            .frame(height: height)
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

/// A tilted 3D Apple map that slowly circles the route: the preview that opens `PathView`.
struct RouteMap: View {
    var route: WalkRoute
    @State private var orbit = 0

    var body: some View {
        let home = route.camera(heading: 336, pitch: 58, fit: 1.9)
        Map(initialPosition: .camera(home), interactionModes: []) {
            RouteLine(points: route.points, lineWidth: 4)
        }
        .mapStyle(.pasos)
        .mapControlVisibility(.hidden)
        .orbiting(trigger: orbit, around: home)
        .task {
            try? await Task.sleep(for: .seconds(1))
            orbit += 1
        }
        .id(route.start)
    }
}

extension MapStyle {
    /// Quiet colours, no points of interest, terrain and buildings in 3D.
    static var pasos: MapStyle {
        .standard(elevation: .realistic, emphasis: .muted, pointsOfInterest: .excludingAll, showsTraffic: false)
    }
}

extension View {
    /// Each time `trigger` changes, flies the map camera to `home` and then
    /// turns it around the route, one turn a minute. MapKit drops the
    /// animation as soon as the map is dragged, pinched or rotated by hand.
    func orbiting(trigger: Int, around home: MapCamera) -> some View {
        mapCameraKeyframeAnimator(trigger: trigger) { camera in
            KeyframeTrack(\MapCamera.centerCoordinate) {
                CubicKeyframe(home.centerCoordinate, duration: 1.4)
            }
            KeyframeTrack(\MapCamera.distance) {
                CubicKeyframe(home.distance, duration: 1.4)
            }
            KeyframeTrack(\MapCamera.pitch) {
                CubicKeyframe(home.pitch, duration: 1.4)
            }
            KeyframeTrack(\MapCamera.heading) {
                LinearKeyframe(camera.heading + 120, duration: 20)
                LinearKeyframe(camera.heading + 240, duration: 20)
                LinearKeyframe(camera.heading + 360, duration: 20)
                LinearKeyframe(camera.heading + 480, duration: 20)
                LinearKeyframe(camera.heading + 600, duration: 20)
                LinearKeyframe(camera.heading + 720, duration: 20)
                LinearKeyframe(camera.heading + 840, duration: 20)
                LinearKeyframe(camera.heading + 960, duration: 20)
                LinearKeyframe(camera.heading + 1080, duration: 20)
            }
        }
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

struct RouteLine: MapContent {
    var points: [Coordinate]
    var lineWidth: CGFloat
    /// The part already covered while the walk is being played back. When
    /// set, the full route dims and this part is drawn over it.
    var trail: [CLLocationCoordinate2D]?
    var showsUser = false

    var body: some MapContent {
        let line = points.map(\.location)
        let casing = StrokeStyle(lineWidth: lineWidth * 2.2, lineCap: .round, lineJoin: .round)
        let stroke = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        MapPolyline(coordinates: line).stroke(.white.opacity(trail == nil ? 1 : 0.7), style: casing)
        if let trail {
            MapPolyline(coordinates: line).stroke(Palette.lilac.opacity(0.35), style: stroke)
            if trail.count > 1 {
                MapPolyline(coordinates: trail).stroke(Palette.coral, style: stroke)
            }
        } else {
            MapPolyline(coordinates: line).stroke(Palette.route, style: stroke)
        }
        if let walker = trail?.last {
            // The walker, while the route plays back.
            Annotation("", coordinate: walker, anchor: .center) {
                Image(systemName: "figure.walk")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Palette.coral, in: .circle)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
            }
        } else if let start = line.first {
            Annotation("", coordinate: start, anchor: .center) {
                Circle()
                    .fill(Palette.lilac)
                    .stroke(.white, lineWidth: 3)
                    .frame(width: 14, height: 14)
            }
        }
        if showsUser {
            // Where you are now, once location access is allowed.
            UserAnnotation()
        }
    }
}

/// A route measured along its length, for playing the walk back.
struct RouteTrack {
    private let points: [CLLocationCoordinate2D]
    /// Metres from the start to each point.
    private let marks: [Double]

    init(_ route: [Coordinate]) {
        points = route.map(\.location)
        var total = 0.0
        var marks: [Double] = []
        for (index, point) in points.enumerated() {
            if index > 0 { total += Self.meters(points[index - 1], point) }
            marks.append(total)
        }
        self.marks = marks
    }

    /// The route up to fraction `t` of its length, and the direction of travel there.
    func walked(to t: Double) -> (trail: [CLLocationCoordinate2D], bearing: Double) {
        guard points.count > 1, let length = marks.last, length > 0 else { return (points, 0) }
        let target = min(max(t, 0), 1) * length
        let next = min(marks.firstIndex { $0 >= target } ?? points.count - 1, points.count - 1)
        guard next > 0 else { return ([points[0]], Self.bearing(points[0], points[1])) }
        let a = points[next - 1], b = points[next]
        let span = marks[next] - marks[next - 1]
        let f = span > 0 ? (target - marks[next - 1]) / span : 1
        let head = CLLocationCoordinate2D(latitude: a.latitude + (b.latitude - a.latitude) * f, longitude: a.longitude + (b.longitude - a.longitude) * f)
        // Look a little ahead so the camera turns into corners smoothly.
        let ahead = points[min(next + 6, points.count - 1)]
        return (Array(points[..<next]) + [head], Self.bearing(a, ahead))
    }

    private static func meters(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        CLLocation(latitude: a.latitude, longitude: a.longitude).distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude))
    }

    private static func bearing(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> Double {
        let lat1 = a.latitude * .pi / 180, lat2 = b.latitude * .pi / 180
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        return (atan2(y, x) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
    }
}

/// A pan that only starts when it moves sideways, so dragging across the
/// chart scrubs through the days while vertical drags still scroll the page.
private struct ScrubGesture: UIGestureRecognizerRepresentable {
    var onChange: (CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        guard recognizer.state == .began || recognizer.state == .changed else { return }
        onChange(context.converter.localLocation.x)
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }
}
