import MapKit
import SwiftUI

/// The walked route on a tilted Apple map. Spin, tilt and zoom with the
/// standard map gestures; the compass returns to north, flat.
struct PathView: View {
    var route: WalkRoute
    @Environment(\.dismiss) private var dismiss
    @State private var position: MapCameraPosition = .automatic
    @State private var heading = 0.0

    var body: some View {
        Map(position: $position, interactionModes: .all) {
            RouteLine(points: route.points, lineWidth: 5)
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
        .onMapCameraChange(frequency: .continuous) { heading = $0.camera.heading }
        .safeAreaInset(edge: .bottom, spacing: 0) { panel }
        .overlay(alignment: .top) { controls }
        .ignoresSafeArea(edges: .bottom)
        .toolbar(.hidden, for: .navigationBar)
        .foregroundStyle(Palette.ink)
        .onAppear { position = .camera(camera(heading: 336, pitch: 54)) }
    }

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
                withAnimation(.smooth) { position = .camera(camera(heading: 0, pitch: 0)) }
            } label: {
                Image(systemName: "location.north.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(Palette.coral)
                    .rotationEffect(.degrees(-heading))
                    .frame(width: 48, height: 48)
                    .background(Palette.card, in: .circle)
                    .shadow(color: .black.opacity(0.08), radius: 12, y: 8)
            }
            .accessibilityLabel("Reset to north")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(route.start.formatted(date: .omitted, time: .shortened)) – \(route.end.formatted(date: .omitted, time: .shortened))")
                .type(15, .medium, line: 24)
                .foregroundStyle(Palette.gray)
            HStack(alignment: .top, spacing: 8) {
                figure(Fmt.distance(route.meters), Fmt.distanceUnit)
                figure("\(Int((route.end.timeIntervalSince(route.start) / 60).rounded()))", "min")
                figure(Fmt.steps(route.steps), "steps")
            }
        }
        .padding(.horizontal, 40)
        .padding(.top, 24)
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

    /// A camera centred on the route, far enough back to see all of it.
    private func camera(heading: Double, pitch: Double) -> MapCamera {
        let lats = route.points.map(\.latitude), lons = route.points.map(\.longitude)
        let minLat = lats.min() ?? 0, maxLat = lats.max() ?? 0
        let minLon = lons.min() ?? 0, maxLon = lons.max() ?? 0
        let center = CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2)
        let a = CLLocation(latitude: minLat, longitude: minLon)
        let b = CLLocation(latitude: maxLat, longitude: maxLon)
        let distance = max(a.distance(from: b) * 3.4, 800)
        return MapCamera(centerCoordinate: center, distance: distance, heading: heading, pitch: pitch)
    }
}
