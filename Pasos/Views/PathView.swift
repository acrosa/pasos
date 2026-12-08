import MapKit
import SwiftUI

/// The walked route on a 3D Apple map. The camera circles the route until
/// the map is touched; Play walks the route from start to finish.
struct PathView: View {
    var route: WalkRoute
    /// Shown as a pane beside the day's numbers (iPad, open iPhone Duo)
    /// instead of pushed full screen.
    var embedded = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var width
    @State private var position: MapCameraPosition = .automatic
    @State private var heading = 0.0
    @State private var orbit = 0
    /// Fraction of the route covered. Nil while the whole route is shown.
    @State private var progress: Double?
    @State private var trail: [CLLocationCoordinate2D]?
    @State private var player: Task<Void, Never>?
    @State private var track: RouteTrack?
    /// Where the follow camera is facing, in degrees.
    @State private var look = 0.0

    private var overview: MapCamera { route.camera(heading: 336, pitch: 62, fit: 2.8) }
    private var playing: Bool { player != nil }

    private var map: some View {
        Map(position: $position, interactionModes: playing ? [] : .all) {
            RouteLine(points: route.points, lineWidth: 5, trail: trail, showsUser: true)
        }
        .mapStyle(.pasos)
        .mapControlVisibility(.hidden)
        .orbiting(trigger: orbit, around: overview)
        .onMapCameraChange(frequency: .continuous) { heading = $0.camera.heading }
    }

    var body: some View {
        VerticalBars { vertical in
            if embedded {
                // A pane: the map runs to the screen edges, the compass and
                // the panel float inside the safe area. The panel is trailing
                // so it stays clear of the map attribution at bottom left.
                Color.clear
                    .overlay(alignment: .top) { controls }
                    .overlay(alignment: .bottomTrailing) { panel(floating: true) }
                    .background {
                        // Rounded where it meets the numbers pane; the other
                        // corners fall on the screen's own.
                        map.clipShape(.rect(cornerRadius: 32)).ignoresSafeArea()
                    }
            } else {
                map
                    // Beside a vertical bar the panel floats as a card; otherwise
                    // it is a sheet across the bottom.
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        if width != .regular { panel(floating: vertical) }
                    }
                    // iPad: a floating card, clear of the map attribution.
                    .overlay(alignment: .bottomTrailing) {
                        if width == .regular { panel(floating: true) }
                    }
                    .overlay(alignment: .top) {
                        // With bars down the side, Back and the compass live in the toolbar.
                        if !vertical { controls }
                    }
                    .ignoresSafeArea(edges: vertical || width == .regular ? [] : .bottom)
                    .toolbar(vertical ? .visible : .hidden, for: .navigationBar)
                    .toolbar {
                        if vertical {
                            ToolbarItem(placement: .primaryAction) {
                                Button("Show whole path", systemImage: "location.north.fill") { finish() }
                            }
                        }
                    }
            }
        }
        .foregroundStyle(Palette.ink)
        .task {
            // Ask once, so the map can show where you are now.
            if !ProcessInfo.processInfo.arguments.contains("-demo") { Whereabouts.ask() }
            position = .camera(overview)
            try? await Task.sleep(for: .seconds(1))
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-play") {
                play()
            } else if arguments.contains("-seek") {
                seek(to: 0.4)
            } else {
                orbit += 1
            }
        }
        .onDisappear { player?.cancel() }
    }

    // MARK: Playback

    /// Moves the walker to fraction `t` of the route and puts the camera
    /// behind it. `snap` faces the direction of travel at once; otherwise
    /// the camera eases round, the short way.
    private func show(_ t: Double, snap: Bool) {
        let track = track ?? RouteTrack(route.points)
        self.track = track
        let step = track.walked(to: t)
        if snap {
            look = step.bearing
        } else {
            let turn = (step.bearing - look + 540).truncatingRemainder(dividingBy: 360) - 180
            look = (look + turn * 0.06 + 360).truncatingRemainder(dividingBy: 360)
        }
        progress = t
        trail = step.trail
        if let head = step.trail.last {
            position = .camera(MapCamera(centerCoordinate: head, distance: 620, heading: look, pitch: 66))
        }
    }

    /// Plays from the current spot, or from the start.
    private func play() {
        player?.cancel()
        let seconds = min(max(route.meters / 120, 12), 30)
        let from = (progress ?? 0) >= 1 ? 0 : (progress ?? 0)
        if progress == nil { show(0, snap: true) }
        player = Task {
            let clock = ContinuousClock()
            let start = clock.now
            while !Task.isCancelled {
                let t = min(from + (clock.now - start) / .seconds(seconds), 1)
                show(t, snap: false)
                if t >= 1 { break }
                try? await Task.sleep(for: .milliseconds(33))
            }
            guard !Task.isCancelled else { return }
            try? await Task.sleep(for: .seconds(0.8))
            guard !Task.isCancelled else { return }
            finish()
        }
    }

    private func pause() {
        player?.cancel()
        player = nil
    }

    /// Jumps to a spot on the route and holds there.
    private func seek(to t: Double) {
        pause()
        show(min(max(t, 0), 1), snap: true)
    }

    /// Returns to circling the whole route.
    private func finish() {
        pause()
        progress = nil
        trail = nil
        orbit += 1
    }

    // MARK: Chrome

    private var controls: some View {
        HStack {
            if !embedded {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(width: 48, height: 48)
                        .background(Palette.card, in: .circle)
                        .shadow(color: .black.opacity(0.08), radius: 12, y: 8)
                }
                .accessibilityLabel("Back")
            }
            Spacer()
            Button {
                finish()
            } label: {
                Image(systemName: "location.north.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(Palette.coral)
                    .rotationEffect(.degrees(-heading))
                    .frame(width: 48, height: 48)
                    .background(Palette.card, in: .circle)
                    .shadow(color: .black.opacity(0.08), radius: 12, y: 8)
            }
            .accessibilityLabel("Show whole path")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func panel(floating: Bool) -> some View {
        let done = progress ?? 1
        return VStack(alignment: .leading, spacing: 16) {
            Text("\(route.isToday ? "" : route.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) + " · ")\(route.start.formatted(date: .omitted, time: .shortened)) – \(route.end.formatted(date: .omitted, time: .shortened))")
                .type(15, .medium, line: 24)
                .foregroundStyle(Palette.gray)
            HStack(spacing: 16) {
                RouteScrubber(progress: done) { seek(to: $0) }
                Button {
                    if playing { pause() } else { play() }
                } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(Palette.card)
                        .frame(width: 48, height: 48)
                        .background(Palette.ink, in: .circle)
                }
                .accessibilityLabel(playing ? "Pause" : "Play walk")
            }
            HStack(alignment: .top, spacing: 8) {
                figure(Fmt.distance(route.meters * done), Fmt.distanceUnit)
                figure("\(Int((Double(route.minutes) * done).rounded()))", "min")
                figure(Fmt.steps(Int((Double(route.steps) * done).rounded())), "steps")
            }
        }
        .padding(.horizontal, floating ? 24 : 40)
        .padding(.top, 24)
        .padding(.bottom, floating ? 24 : 56)
        .frame(maxWidth: floating ? 400 : .infinity, alignment: .leading)
        .background(Palette.card, in: .rect(topLeadingRadius: floating ? 28 : 32, bottomLeadingRadius: floating ? 28 : 0, bottomTrailingRadius: floating ? 28 : 0, topTrailingRadius: floating ? 28 : 32))
        .shadow(color: .black.opacity(floating ? 0.12 : 0.06), radius: floating ? 24 : 12, y: floating ? 8 : -8)
        .padding(floating ? 16 : 0)
    }

    private func figure(_ value: String, _ unit: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).type(24, .semibold, line: 32, tracking: -0.4)
            Text(unit).type(13, .medium, line: 16).foregroundStyle(Palette.gray)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// A row of bars, like the step gauge laid flat, that fills as the walk
/// plays. Drag or tap anywhere on it to jump to that part of the route.
private struct RouteScrubber: View {
    var progress: Double
    var onSeek: (Double) -> Void

    private let count = 32

    var body: some View {
        let lit = Int((min(max(progress, 0), 1) * Double(count)).rounded())
        GeometryReader { proxy in
            HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { index in
                    Capsule()
                        .fill(index < lit ? Palette.warm(Double(index) / Double(count - 1)) : Palette.track)
                        .frame(width: 4, height: index == lit - 1 && lit < count ? 32 : 24)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { onSeek($0.location.x / max(proxy.size.width, 1)) }
            )
        }
        .frame(height: 48)
        .sensoryFeedback(.selection, trigger: lit)
        .accessibilityElement()
        .accessibilityLabel("Position on path")
        .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
        .accessibilityAdjustableAction { direction in
            onSeek(progress + (direction == .increment ? 0.1 : -0.1))
        }
    }
}

/// Location is only ever used to draw the "you are here" dot on the map.
@MainActor
private enum Whereabouts {
    private static let manager = CLLocationManager()

    static func ask() {
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
    }
}
