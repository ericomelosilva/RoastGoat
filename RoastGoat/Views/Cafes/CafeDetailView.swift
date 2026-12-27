import MapKit
import SwiftData
import SwiftUI
import UIKit

/// Full Cafe card matching the Page 2 layout:
/// shop photo, city stamp, roaster link, expandable vibes & favorite drinks,
/// embedded Apple MapKit mini-map with tap-to-route, multi-location links,
/// tagged beans, and rendered Cafe Mad Libs review.
struct CafeDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Cafe.name) private var allCafes: [Cafe]
    @Bindable var cafe: Cafe

    @State private var showingEditor = false
    @State private var showingDeleteConfirm = false
    @State private var showingRouteOptions = false
    @State private var showingAddDrink = false
    @State private var newDrinkText = ""
    @State private var renderedShareImage: Image?

    @State private var selectedRoaster: Roaster?
    @State private var selectedSiblingCafe: Cafe?
    @State private var selectedBean: Bean?

    private var swatch: RoastCardSwatch {
        RoastCardSwatch.forSeed(cafe.id)
    }

    private var siblingLocations: [Cafe] {
        let group = cafe.locationGroupID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !group.isEmpty else { return [] }
        return allCafes.filter {
            $0.id != cafe.id
                && $0.locationGroupID.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == group
        }
    }

    private var linkedBeans: [Bean] {
        (cafe.taggedBeans ?? []).sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Cafe Card") {
                    PassportToolbarButton(title: "Done") {
                        dismiss()
                    }
                } trailing: {
                    HStack(spacing: 10) {
                        if let shareImage = renderedShareImage {
                            ShareLink(
                                item: shareImage,
                                preview: SharePreview(
                                    "\(cafe.name) — Roast Goat",
                                    image: shareImage
                                )
                            ) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(RoastPalette.darkInk)
                                    .frame(width: 28, height: 28)
                                    .background(RoastPalette.softLinen, in: RoundedRectangle(cornerRadius: 6))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .strokeBorder(RoastPalette.darkInk.opacity(0.24), lineWidth: 0.9)
                                    )
                            }
                            .accessibilityLabel("Share Card")
                        }

                        PassportToolbarButton(title: "Edit", prominent: true) {
                            showingEditor = true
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
                        .accessibilityLabel("Delete Cafe")
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        cardHeader

                        DottedRule(color: swatch.border)

                        detailsSection

                        if cafe.hasCoordinates {
                            DottedRule(color: swatch.border)
                            mapSection
                        }

                        if !siblingLocations.isEmpty {
                            DottedRule(color: swatch.border)
                            otherLocationsSection
                        }

                        if !linkedBeans.isEmpty {
                            DottedRule(color: swatch.border)
                            taggedBeansSection
                        }

                        DottedRule(color: swatch.border)

                        reviewSection
                    }
                    .padding(22)
                    .letterpressCard(swatch: swatch, cornerRadius: 24)
                    .shadow(color: RoastPalette.darkInk.opacity(0.16), radius: 14, y: 6)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                refreshShareImage()
            }
            .onChange(of: showingEditor) { _, isShowing in
                if !isShowing {
                    refreshShareImage()
                }
            }
            .fullScreenCover(isPresented: $showingEditor) {
                CafeEditorView(cafeToEdit: cafe)
            }
            .fullScreenCover(item: $selectedRoaster) { roaster in
                RoasterProfileView(roaster: roaster)
            }
            .fullScreenCover(item: $selectedSiblingCafe) { sibling in
                CafeDetailView(cafe: sibling)
            }
            .fullScreenCover(item: $selectedBean) { bean in
                BeanDetailView(bean: bean)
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
            .alert("Delete this cafe?", isPresented: $showingDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    modelContext.delete(cafe)
                    try? modelContext.save()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently remove “\(cafe.name)” from your journal and iCloud.")
            }
        }
    }

    // MARK: - Card Header & Shop Photo

    private var cardHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let data = cafe.shopPhotoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 210)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(swatch.border, lineWidth: 1)
                    )
            } else {
                Button {
                    showingEditor = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(swatch.accentInk)
                        Text("Add shop photo")
                            .font(RoastTypography.specLabel(11))
                            .tracking(0.8)
                            .foregroundStyle(swatch.secondaryInk)
                        Spacer()
                    }
                    .padding(14)
                    .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.1, dash: [6, 4]))
                            .foregroundStyle(swatch.border)
                    )
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    if !cafe.cityNeighborhoodDisplay.isEmpty {
                        Text(cafe.cityNeighborhoodDisplay.uppercased())
                            .font(RoastTypography.sectionHeading(10.5))
                            .tracking(1.1)
                            .foregroundStyle(swatch.accentInk)
                    }

                    Text(cafe.name.isEmpty ? "Untitled Cafe" : cafe.name)
                        .font(RoastTypography.cardTitle(24))
                        .foregroundStyle(swatch.primaryInk)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    if !cafe.city.isEmpty {
                        CityStampView(
                            city: cafe.city,
                            countryCode: cafe.countryCode,
                            ink: swatch.primaryInk
                        )
                    }
                    if let tier = cafe.ratingTier {
                        RatingBadgeView(tier: tier, tilted: true, onSwatch: swatch)
                    }
                }
            }
        }
    }

    // MARK: - Details (Roaster, Vibes, Favorite Drinks)

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Tappable Roaster link
            if let roaster = cafe.roaster {
                Button {
                    Haptics.lightTap()
                    selectedRoaster = roaster
                } label: {
                    HStack {
                        Text("ROASTER")
                            .font(RoastTypography.specLabel(10))
                            .tracking(0.9)
                            .foregroundStyle(swatch.secondaryInk)
                        Spacer()
                        HStack(spacing: 5) {
                            Text(roaster.name)
                                .font(RoastTypography.specValue(14.5))
                                .foregroundStyle(swatch.primaryInk)
                            Image(systemName: "arrow.up.right")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(swatch.accentInk)
                        }
                    }
                    .padding(.bottom, 6)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(swatch.innerRule).frame(height: 0.8)
                    }
                }
                .buttonStyle(.plain)
            }

            // Vibes
            VStack(alignment: .leading, spacing: 8) {
                Text("VIBE")
                    .font(RoastTypography.sectionHeading(10.5))
                    .tracking(1.4)
                    .foregroundStyle(swatch.accentInk)

                if cafe.vibes.isEmpty {
                    Text("No vibes tagged yet.")
                        .font(RoastTypography.workSans(13, weight: .regular, italic: true))
                        .foregroundStyle(swatch.secondaryInk)
                } else {
                    MadLibsFlowLayout(horizontalSpacing: 7, lineSpacing: 7) {
                        ForEach(cafe.vibes, id: \.self) { vibe in
                            Text(vibe.uppercased())
                                .font(RoastTypography.specLabel(10))
                                .tracking(0.7)
                                .foregroundStyle(swatch.primaryInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(swatch.border, lineWidth: 0.9)
                                )
                        }
                    }
                }
            }

            // Favorite Drinks (+) with quick inline add
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("FAVORITE DRINKS")
                        .font(RoastTypography.sectionHeading(10.5))
                        .tracking(1.4)
                        .foregroundStyle(swatch.accentInk)
                    Spacer()
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                            showingAddDrink.toggle()
                        }
                    } label: {
                        Image(systemName: showingAddDrink ? "minus.circle.fill" : "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(swatch.primaryInk)
                    }
                    .accessibilityLabel("Add Favorite Drink")
                }

                if showingAddDrink {
                    HStack(spacing: 8) {
                        TextField("e.g. oat capp, espresso tonic…", text: $newDrinkText)
                            .font(RoastTypography.workSans(14))
                            .foregroundStyle(swatch.primaryInk)
                            .tint(swatch.primaryInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(swatch.border, lineWidth: 1)
                            )

                        Button("ADD") {
                            addDrink()
                        }
                        .buttonStyle(RoastPrimaryButtonStyle(cornerRadius: 8))
                        .disabled(newDrinkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                if cafe.favoriteDrinks.isEmpty {
                    Text("No favorite drinks logged yet.")
                        .font(RoastTypography.workSans(13, weight: .regular, italic: true))
                        .foregroundStyle(swatch.secondaryInk)
                } else {
                    MadLibsFlowLayout(horizontalSpacing: 7, lineSpacing: 7) {
                        ForEach(cafe.favoriteDrinks, id: \.self) { drink in
                            HStack(spacing: 5) {
                                Image(systemName: "cup.and.saucer.fill")
                                    .font(.system(size: 9))
                                    .foregroundStyle(swatch.accentInk)
                                Text(drink)
                                    .font(RoastTypography.workSans(13, weight: .medium))
                                    .foregroundStyle(swatch.primaryInk)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .strokeBorder(swatch.border, lineWidth: 0.9)
                            )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Embedded Map View (click to route to shop)

    @ViewBuilder
    private var mapSection: some View {
        if let lat = cafe.latitude, let lon = cafe.longitude {
            let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            let region = MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
            )

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("MAP VIEW")
                        .font(RoastTypography.sectionHeading(10.5))
                        .tracking(1.4)
                        .foregroundStyle(swatch.accentInk)
                    Spacer()
                    Text("TAP TO ROUTE")
                        .font(RoastTypography.specLabel(9.5))
                        .tracking(0.8)
                        .foregroundStyle(swatch.secondaryInk)
                }

                Button {
                    Haptics.lightTap()
                    showingRouteOptions = true
                } label: {
                    Map(initialPosition: .region(region), interactionModes: []) {
                        Marker(cafe.name, systemImage: "cup.and.saucer.fill", coordinate: coordinate)
                            .tint(RoastPalette.milkyCoffee)
                    }
                    .frame(height: 156)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(swatch.border, lineWidth: 1.1)
                    )
                    .overlay(alignment: .bottomTrailing) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                .font(.caption2)
                            Text("ROUTE")
                                .font(RoastTypography.spaceMono(9.5, bold: true))
                                .tracking(0.8)
                        }
                        .foregroundStyle(RoastPalette.darkInk)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoastPalette.wholeWheat.opacity(0.94), in: RoundedRectangle(cornerRadius: 6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .strokeBorder(RoastPalette.darkInk.opacity(0.28), lineWidth: 0.8)
                        )
                        .padding(10)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Multi-Location Links

    private var otherLocationsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("OTHER LOCATIONS")
                .font(RoastTypography.sectionHeading(10.5))
                .tracking(1.4)
                .foregroundStyle(swatch.accentInk)

            VStack(spacing: 8) {
                ForEach(siblingLocations) { sibling in
                    Button {
                        Haptics.lightTap()
                        selectedSiblingCafe = sibling
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(sibling.name)
                                    .font(RoastTypography.workSans(14.5, weight: .semibold))
                                    .foregroundStyle(swatch.primaryInk)
                                if !sibling.cityNeighborhoodDisplay.isEmpty {
                                    Text(sibling.cityNeighborhoodDisplay)
                                        .font(RoastTypography.workSans(12))
                                        .foregroundStyle(swatch.secondaryInk)
                                }
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(swatch.accentInk)
                        }
                        .padding(11)
                        .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(swatch.innerRule, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Tagged Beans

    private var taggedBeansSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ROASTS FROM HERE")
                .font(RoastTypography.sectionHeading(10.5))
                .tracking(1.4)
                .foregroundStyle(swatch.accentInk)

            VStack(spacing: 8) {
                ForEach(linkedBeans) { bean in
                    Button {
                        Haptics.lightTap()
                        selectedBean = bean
                    } label: {
                        HStack(spacing: 10) {
                            if !bean.originCountryCode.isEmpty {
                                OriginCodePill(countryCode: bean.originCountryCode, ink: swatch.primaryInk)
                            }
                            Text(bean.name)
                                .font(RoastTypography.workSans(14.5, weight: .semibold))
                                .foregroundStyle(swatch.primaryInk)
                            Spacer()
                            if let tier = bean.ratingTier {
                                RatingBadgeView(tier: tier, compact: true, onSwatch: swatch)
                            }
                        }
                        .padding(11)
                        .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .strokeBorder(swatch.innerRule, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - REVIEW Section

    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("REVIEW")
                .font(RoastTypography.sectionHeading(11))
                .tracking(1.8)
                .foregroundStyle(swatch.accentInk)

            if cafe.renderedMadLibsReview != nil {
                CafeMadLibsRenderedView(cafe: cafe, swatch: swatch)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(swatch.insetSurface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(swatch.innerRule, lineWidth: 1)
                    )
            } else {
                Text("Finish the Mad Libs prompts in Edit to complete this cafe review.")
                    .font(RoastTypography.workSans(14, weight: .regular, italic: true))
                    .foregroundStyle(swatch.secondaryInk)
            }
        }
    }

    private func addDrink() {
        let trimmed = newDrinkText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !cafe.favoriteDrinks.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            cafe.favoriteDrinks.append(trimmed)
            cafe.updatedAt = Date()
            try? modelContext.save()
            refreshShareImage()
        }
        newDrinkText = ""
        showingAddDrink = false
        Haptics.lightTap()
    }

    private func refreshShareImage() {
        renderedShareImage = ShareableCafeCardView.renderImage(for: cafe)
    }
}
