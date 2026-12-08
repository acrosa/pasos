import SwiftUI

struct HealthAccessView: View {
    @Environment(StepsModel.self) private var model
    @Environment(\.horizontalSizeClass) private var width
    @State private var connecting = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 0) {
                Text("Connect").type(40, .semibold, line: 48, tracking: -1.2)
                Text("Health").type(40, .semibold, line: 48, tracking: -1.2)
            }
            .padding(.horizontal, 24)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                AccessRow(title: "Steps") { Footprint().fill(Palette.gray).frame(width: 9, height: 22) }
                AccessRow(title: "Distance") { Image(systemName: "point.topleft.down.to.point.bottomright.curvepath") }
                AccessRow(title: "Active energy") { Image(systemName: "flame") }
                AccessRow(title: "Heart rate") { Image(systemName: "heart") }
            }
            .card(padding: 0)
            .padding(.top, 32)

            Text(UIDevice.current.userInterfaceIdiom == .pad ? "Read only. Stays on your iPad." : "Read only. Stays on your iPhone.")
                .type(13, line: 16)
                .foregroundStyle(Palette.gray)
                .padding(.horizontal, 24)
                .padding(.top, 16)

            Button {
                connecting = true
                Task { await model.connect() }
            } label: {
                Text("Continue")
                    .type(17, .semibold, line: 56)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(Palette.card)
                    .background(Palette.ink, in: .rect(cornerRadius: 16))
            }
            .disabled(connecting)
            .padding(.top, 32)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        // On iPad the phone-width column sits in the middle of the screen.
        .frame(maxWidth: width == .regular ? 480 : .infinity, maxHeight: width == .regular ? 720 : .infinity, alignment: .bottomLeading)
        .background(alignment: .topTrailing) {
            Footprint()
                .fill(Palette.mark)
                .frame(width: 120, height: 288)
                .rotationEffect(.degrees(21))
                .padding(.top, 40)
                .padding(.trailing, 44)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.ground)
        .foregroundStyle(Palette.ink)
    }
}

private struct AccessRow<Icon: View>: View {
    var title: LocalizedStringKey
    @ViewBuilder var icon: Icon

    var body: some View {
        HStack(spacing: 16) {
            icon
                .font(.system(size: 17))
                .foregroundStyle(Palette.gray)
                .frame(width: 24, height: 24)
            Text(title).type(17, .medium, line: 24)
            Spacer(minLength: 0)
        }
        .frame(height: 56)
        .padding(.horizontal, 24)
    }
}
