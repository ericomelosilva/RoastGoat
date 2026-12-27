import SwiftUI

/// Stationery-styled routing drawer matching the active Roast Goat color palette,
/// replacing iOS's default `confirmationDialog` action sheet across Cafes, Uncharted, and Globe View.
struct RoutePickerSheet: View {
    @Environment(\.dismiss) private var dismiss

    let destinationName: String
    let subtitle: String
    let latitude: Double
    let longitude: Double

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Directions", showDrawerHandle: true) {
                    EmptyView()
                } trailing: {
                    PassportToolbarButton(title: "Close") {
                        dismiss()
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(destinationName.isEmpty ? "Selected Cafe" : destinationName)
                            .font(RoastTypography.cardTitle(16))
                            .foregroundStyle(RoastPalette.darkInk)
                            .lineLimit(1)

                        if !subtitle.isEmpty {
                            Text(subtitle)
                                .font(RoastTypography.workSans(12.5, weight: .medium))
                                .foregroundStyle(RoastPalette.secondaryText)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 2)

                    routeOptionRow(
                        icon: "map.fill",
                        title: "APPLE MAPS",
                        subtitle: "Open walking directions in Apple Maps"
                    ) {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            CafeMapService.routeInAppleMaps(
                                name: destinationName,
                                latitude: latitude,
                                longitude: longitude
                            )
                        }
                    }

                    routeOptionRow(
                        icon: "location.north.circle.fill",
                        title: "GOOGLE MAPS",
                        subtitle: CafeMapService.isGoogleMapsInstalled
                            ? "Open walking directions in Google Maps"
                            : "Open directions in Google Maps web"
                    ) {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            CafeMapService.routeInGoogleMaps(
                                name: destinationName,
                                latitude: latitude,
                                longitude: longitude
                            )
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(16)
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .roastDrawerPresentation(detents: [.height(296)])
    }

    private func routeOptionRow(
        icon: String,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            Haptics.lightTap()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(RoastPalette.darkInk)
                    .frame(width: 36, height: 36)
                    .background(RoastPalette.inputSurface, in: Circle())
                    .overlay(
                        Circle()
                            .strokeBorder(
                                RoastPalette.darkInk.opacity(0.30),
                                style: StrokeStyle(lineWidth: 0.9, dash: [3, 2])
                            )
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(RoastTypography.spaceMono(12, bold: true))
                        .tracking(0.8)
                        .foregroundStyle(RoastPalette.darkInk)
                    Text(subtitle)
                        .font(RoastTypography.workSans(12.5))
                        .foregroundStyle(RoastPalette.secondaryText)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(RoastCardSwatch.linen.accentInk)
            }
            .padding(14)
            .letterpressCard(swatch: .linen, cornerRadius: 14)
        }
        .buttonStyle(.plain)
    }
}
