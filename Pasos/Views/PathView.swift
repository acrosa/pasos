import MapKit
import SwiftUI

/// The walked route on a 3D Apple map. The camera circles the route until
/// the map is touched; Play walks the route from start to finish.
struct PathView: View {
    var route: WalkRoute
    @Environment(\.dismiss) private var dismiss
    @State private var position: MapCameraPosition = .automatic
    @State private var heading = 0.0
    @State private var orbit = 0
    /// Fraction of the route covered, while the walk is playing.
    @State private var progress: Double?
    @State private var trail: [CLLocationCoordinate2D]?
    @State private var player: Task<Void, Never>?

    private var overview: MapCamera { route.camera(heading: 336, pitch: 62, fit: 2.8) }

    var body: some View {
        Map(position: $position, interactionModes: progress == nil ? .all : []) {
            RouteLine(points: route.points, lineWidth: 5, trail: trail)
        }
        .mapStyle(.pasos)
        .mapControlVisibility(.hidden)
        .orbiting(trigger: orbit, around: overview)
        .onMapCameraChange(frequency: .continuous) { heading = $0.camera.heading }
        .safeAreaInset(edge: .bottom, spacing: 0) { panel }
        .overlay(alignment: .top) { controls }
        .ignoresSafeArea(edges: .bottom)
        .toolbar(.hidden, for: .navigationBar)
        .foregroundStyle(Palette.ink)
        .task {
            position = .camera(overview)
            try? await Task.sleep(for: .seconds(1))
            if ProcessInfo.processInfo.arguments.contains("-play") { play() } else { orbit += 1 }
        }
        .onDisappear { player?.cancel() }
    }

    // MARK: Playback

    private func play() {
        player?.cancel()
        let track = RouteTrack(route.points)
        let seconds = min(max(route.meters / 120, 12), 30)
        player = Task {
            let clock = ContinuousClock()
            let start = clock.now
            var look = track.walked(to: 0).bearing
            while !Task.isCancelled {
                let t = min((clock.now - start) / .seconds(seconds), 1)
                let step = track.walked(to: t)
                // Ease the camera towards the direction of travel, the short way round.
                let turn = (step.bearing - look + 540).truncatingRemainder(dividingBy: 360) - 180
                look = (look + turn * 0.06 + 360).truncatingRemainder(dividingBy: 360)
                progress = t
                trail = step.trail
                if let head = step.trail.last {
                    position = .camera(MapCamera(centerCoordinate: head, distance: 620, heading: look, pitch: 66))
                }
                if t >= 1 { break }
                try? await Task.sleep(for: .milliseconds(33))
            }
            guard !Task.isCancelled else { return }
            try? await Task.sleep(for: .seconds(0.8))
            guard !Task.isCancelled else { return }
            finish()
        }
    }

    /// Ends playback and returns to circling the whole route.
    private func finish() {
        player?.cancel()
        player = nil
        progress = nil
        trail = nil
        orbit += 1
    }

    // MARK: Chrome

    private var controls: some View {
        HStack {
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

    private var panel: some View {
        let done = progress ?? 1
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Text("\(route.isToday ? "" : route.start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)) + " · ")\(route.start.formatted(date: .omitted, time: .shortened)) – \(route.end.formatted(date: .omitted, time: .shortened))")
                    .type(15, .medium, line: 24)
                    .foregroundStyle(Palette.gray)
                Spacer(minLength: 0)
                Button {
                    if progress == nil { play() } else { finish() }
                } label: {
                    Image(systemName: progress == nil ? "play.fill" : "stop.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(Palette.card)
                        .frame(width: 48, height: 48)
                        .background(Palette.ink, in: .circle)
                }
                .accessibilityLabel(progress == nil ? "Play walk" : "Stop")
            }
            HStack(alignment: .top, spacing: 8) {
                figure(Fmt.distance(route.meters * done), Fmt.distanceUnit)
                figure("\(Int((Double(route.minutes) * done).rounded()))", "min")
                figure(Fmt.steps(Int((Double(route.steps) * done).rounded())), "steps")
            }
        }
        .padding(.horizontal, 40)
        .padding(.top, 16)
        .padding(.bottom, 56)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: .rect(topLeadingRadius: 32, topTrailingRadius: 32))
        .shadow(color: .black.opacity(0.06), radius: 12, y: -8)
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
