import MapKit
import SwiftData
import SwiftUI

/// Lightweight detail view for an Uncharted (unvisited) cafe with embedded map routing
/// and a prominent one-tap "We Went — Upgrade to Cafe Card" action.
struct UnchartedDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Bindable var cafe: Cafe

    @State private var showingUnchartedEditor = false
    @State private var showingUpgradeToCafe = false
    @State private var showingDeleteConfirm = false
    @State private var showingRouteOptions = false
    @State private var selectedRoaster: Roaster?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Uncharted") {
                    PassportToolbarButton(title: "Done") {
                        dismiss()
                    }
                } trailing: {
                    HStack(spacing: 10) {
                        PassportToolbarButton(title: "Edit", prominent: true) {
                            showingUnchartedEditor = true
                        }
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(RoastPalette.darkInk.opacity(0.75))
                                .frame(width: 28, height: 28)
                                .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 0.9)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Delete Uncharted Cafe")
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Header
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("UNCHARTED SPOT")
                                    .font(RoastTypography.spaceMono(9.5, bold: true))
                                    .tracking(1.1)
                                    .foregroundStyle(RoastPalette.darkInk)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(RoastPalette.cream, in: RoundedRectangle(cornerRadius: 5))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5)
                                            .strokeBorder(RoastPalette.darkInk.opacity(0.28), lineWidth: 0.8)
                                    )

                                Text(cafe.name.isEmpty ? "Untitled Spot" : cafe.name)
                                    .font(RoastTypography.cardTitle(24))
                                    .foregroundStyle(RoastPalette.darkInk)

                                if !cafe.cityNeighborhoodDisplay.isEmpty {
                                    Text(cafe.cityNeighborhoodDisplay)
                                        .font(RoastTypography.workSans(14, weight: .medium))
                                        .foregroundStyle(RoastPalette.secondaryText)
                                }
                            }

                            Spacer()

                            if !cafe.city.isEmpty {
                                CityStampView(
                                    city: cafe.city,
                                    countryCode: cafe.countryCode,
                                    ink: RoastPalette.milkyCoffee
                                )
                            }
                        }

                        // Prominent Upgrade CTA
                        Button {
                            Haptics.mediumTap()
                            showingUpgradeToCafe = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.seal.fill")
                                Text("WE WENT! UPGRADE TO CAFE CARD")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(RoastPrimaryButtonStyle(cornerRadius: 12))

                        // Embedded Map Preview
                        if let lat = cafe.latitude, let lon = cafe.longitude {
                            DottedRule()
                            mapPreview(latitude: lat, longitude: lon)
                        }

                        // Optional Subfields
                        if cafe.roaster != nil || !cafe.vibes.isEmpty || !cafe.favoriteDrinks.isEmpty || !cafe.wishlistNotes.isEmpty {
                            DottedRule()

                            VStack(alignment: .leading, spacing: 14) {
                                if let roaster = cafe.roaster {
                                    Button {
                                        selectedRoaster = roaster
                                    } label: {
                                        HStack {
                                            Text("ROASTER")
                                                .font(RoastTypography.specLabel(10))
                                                .foregroundStyle(RoastPalette.milkyCoffee)
                                            Spacer()
                                            HStack(spacing: 4) {
                                                Text(roaster.name)
                                                    .font(RoastTypography.specValue(14.5))
                                                    .foregroundStyle(RoastPalette.darkInk)
                                                Image(systemName: "arrow.up.right")
                                                    .font(.caption2.weight(.bold))
                                                    .foregroundStyle(RoastPalette.milkyCoffee)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }

                                if !cafe.vibes.isEmpty {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("VIBE")
                                            .font(RoastTypography.specLabel(10))
                                            .foregroundStyle(RoastPalette.milkyCoffee)
                                        MadLibsFlowLayout(horizontalSpacing: 6, lineSpacing: 6) {
                                            ForEach(cafe.vibes, id: \.self) { vibe in
                                                Text(vibe.uppercased())
                                                    .font(RoastTypography.specLabel(9.5))
                                                    .foregroundStyle(RoastPalette.darkInk)
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 4)
                                                    .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 5))
                                            }
                                        }
                                    }
                                }

                                if !cafe.favoriteDrinks.isEmpty {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("DRINKS TO TRY")
                                            .font(RoastTypography.specLabel(10))
                                            .foregroundStyle(RoastPalette.milkyCoffee)
                                        MadLibsFlowLayout(horizontalSpacing: 6, lineSpacing: 6) {
                                            ForEach(cafe.favoriteDrinks, id: \.self) { drink in
                                                Text(drink)
                                                    .font(RoastTypography.workSans(13, weight: .medium))
                                                    .foregroundStyle(RoastPalette.darkInk)
                                                    .padding(.horizontal, 9)
                                                    .padding(.vertical, 4)
                                                    .background(RoastPalette.cream.opacity(0.8), in: RoundedRectangle(cornerRadius: 5))
                                            }
                                        }
                                    }
                                }

                                if !cafe.wishlistNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("NOTES")
                                            .font(RoastTypography.specLabel(10))
                                            .foregroundStyle(RoastPalette.milkyCoffee)
                                        Text(cafe.wishlistNotes)
                                            .font(RoastTypography.madLibsProse(14.5))
                                            .foregroundStyle(RoastPalette.darkInk)
                                    }
                                }
                            }
                        }
                    }
                    .padding(22)
                    .background(
                        ZStack {
                            LinearGradient(
                                colors: [RoastPalette.softLinen, RoastPalette.inputSurface],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            PaperGrainOverlay(intensity: 0.055, seed: 419)
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(
                                RoastPalette.milkyCoffee.opacity(0.62),
                                style: StrokeStyle(lineWidth: 1.4, dash: [7, 4])
                            )
                    )
                    .shadow(color: RoastPalette.darkInk.opacity(0.14), radius: 14, y: 6)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .fullScreenCover(isPresented: $showingUnchartedEditor) {
                UnchartedEditorView(cafeToEdit: cafe)
            }
            .fullScreenCover(isPresented: $showingUpgradeToCafe) {
                CafeEditorView(
                    cafeToEdit: cafe,
                    upgradingFromUncharted: true,
                    onUpgraded: {
                        dismiss()
                    }
                )
            }
            .fullScreenCover(item: $selectedRoaster) { roaster in
                RoasterProfileView(roaster: roaster)
            }
            .confirmationDialog("Route to \(cafe.name)", isPresented: $showingRouteOptions, titleVisibility: .visible) {
                if let lat = cafe.latitude, let lon = cafe.longitude {
                    Button("Open in Apple Maps") {
                        CafeMapService.routeInAppleMaps(name: cafe.name, latitude: lat, longitude: lon)
                    }
                    Button("Open in Google Maps") {
                        CafeMapService.routeInGoogleMaps(name: cafe.name, latitude: lat, longitude: lon)
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Remove from Uncharted?", isPresented: $showingDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    modelContext.delete(cafe)
                    try? modelContext.save()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes “\(cafe.name)” from your Uncharted list.")
            }
        }
    }

    private func mapPreview(latitude: Double, longitude: Double) -> some View {
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let region = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.009, longitudeDelta: 0.009)
        )

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("MAP VIEW")
                    .font(RoastTypography.sectionHeading(10.5))
                    .tracking(1.4)
                    .foregroundStyle(RoastPalette.milkyCoffee)
                Spacer()
                Text("TAP TO ROUTE")
                    .font(RoastTypography.specLabel(9.5))
                    .foregroundStyle(RoastPalette.secondaryText)
            }

            Button {
                Haptics.lightTap()
                showingRouteOptions = true
            } label: {
                Map(initialPosition: .region(region), interactionModes: []) {
                    Marker(cafe.name, systemImage: "mappin", coordinate: coordinate)
                        .tint(RoastPalette.milkyCoffee)
                }
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(RoastPalette.cardBorder, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }
}
