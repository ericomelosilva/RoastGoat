import MapKit
import PhotosUI
import SwiftData
import SwiftUI
import UIKit

/// Create / Edit screen for Cafes matching the Page 2 `Cafe (Blank)` layout:
/// shop photo, Name, City – Neighborhood, Apple MapKit place lookup, Roaster link,
/// expandable Vibe (+) & Favorite Drink(s) (+), multi-location linking, and inline Cafe Mad Libs.
struct CafeEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Roaster.name) private var roasters: [Roaster]
    @Query(sort: \Cafe.name) private var existingCafes: [Cafe]

    let cafeToEdit: Cafe?
    let upgradingFromUncharted: Bool
    let onUpgraded: (() -> Void)?

    // Photo
    @State private var shopPhotoData: Data?
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showingCamera = false

    // Core Details
    @State private var name = ""
    @State private var city = ""
    @State private var neighborhood = ""
    @State private var countryCode = ""
    @State private var websiteURL = ""
    @State private var latitude: Double?
    @State private var longitude: Double?

    // MapKit Place Search
    @State private var placeQuery = ""
    @State private var placeMatches: [CafeMapService.PlaceMatch] = []
    @State private var isSearchingPlaces = false

    // Roaster & Multi-location
    @State private var selectedRoasterID: UUID?
    @State private var newRoasterName = ""
    @State private var showingNewRoasterField = false
    @State private var locationGroupID = ""

    // Expandable Vibes & Drinks
    @State private var vibes: [String] = []
    @State private var customVibeText = ""
    @State private var favoriteDrinks: [String] = []
    @State private var customDrinkText = ""

    // Cafe Mad Libs Review
    @State private var ratingTier: RatingTier?
    @State private var reviewFeelingNoun = ""
    @State private var reviewAtmosphereAdj = ""
    @State private var reviewBaristaAdj1 = ""
    @State private var reviewBaristaAdj2 = ""
    @State private var reviewDrinkFreq = ""
    @State private var reviewDrinkAdj = ""
    @State private var reviewComeHereVerbPhrase = ""

    private let vibePresets = ["sit-in", "take-away", "hang out", "tiny", "sunlit", "bakery", "work-friendly"]
    private let drinkPresets = ["oat capp", "cortado", "pour over", "espresso tonic", "matcha", "cold brew"]

    init(
        cafeToEdit: Cafe? = nil,
        upgradingFromUncharted: Bool = false,
        onUpgraded: (() -> Void)? = nil
    ) {
        self.cafeToEdit = cafeToEdit
        self.upgradingFromUncharted = upgradingFromUncharted
        self.onUpgraded = onUpgraded
    }

    private var isEditing: Bool { cafeToEdit != nil }

    private var headerTitle: String {
        if upgradingFromUncharted { return "Upgrade to Cafe" }
        return isEditing ? "Edit Cafe" : "New Cafe"
    }

    private var otherCafesForLinking: [Cafe] {
        existingCafes.filter { $0.id != cafeToEdit?.id }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: headerTitle) {
                    PassportToolbarButton(title: "Cancel") {
                        dismiss()
                    }
                } trailing: {
                    PassportToolbarButton(
                        title: "Save",
                        prominent: true,
                        disabled: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ) {
                        saveCafe()
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        mapSearchSection

                        DottedRule()

                        detailsSection

                        DottedRule()

                        shopPhotoSection

                        DottedRule()

                        vibeAndDrinksSection

                        DottedRule()

                        multiLocationSection

                        DottedRule()

                        reviewSection
                    }
                    .padding(20)
                    .letterpressCard(swatch: .linen, cornerRadius: 24)
                    .shadow(color: RoastPalette.darkInk.opacity(0.14), radius: 14, y: 6)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 40)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear(perform: loadInitialValues)
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let rawData = try? await newItem.loadTransferable(type: Data.self),
                       let compressed = ImageCompressor.compress(rawData) {
                        await MainActor.run {
                            shopPhotoData = compressed
                        }
                    }
                }
            }
            .fullScreenCover(isPresented: $showingCamera) {
                CameraPickerView { image in
                    if let compressed = ImageCompressor.compress(image) {
                        shopPhotoData = compressed
                    }
                }
                .ignoresSafeArea()
            }
        }
    }

    // MARK: - Shop Photo Section

    private var shopPhotoSection: some View {
        VStack(spacing: 12) {
            ZStack {
                if let data = shopPhotoData, let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 200)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(RoastPalette.cardBorder, lineWidth: 1)
                        )
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.system(size: 30, weight: .light))
                            .foregroundStyle(RoastPalette.milkyCoffee)
                        Text("(shop photo)")
                            .font(RoastTypography.workSans(14, weight: .regular, italic: true))
                            .foregroundStyle(RoastPalette.secondaryText)
                    }
                    .frame(height: 152)
                    .frame(maxWidth: .infinity)
                    .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.3, dash: [7, 5]))
                            .foregroundStyle(RoastPalette.milkyCoffee.opacity(0.55))
                    )
                }
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label(shopPhotoData == nil ? "Choose Photo" : "Change Photo", systemImage: "photo.on.rectangle")
                        .font(RoastTypography.workSans(13, weight: .semibold))
                        .foregroundStyle(RoastPalette.darkInk)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(RoastPalette.eucalyptus, in: RoundedRectangle(cornerRadius: 10))
                }

                if CameraPickerView.isCameraAvailable {
                    Button {
                        showingCamera = true
                    } label: {
                        Label("Camera", systemImage: "camera")
                            .font(RoastTypography.workSans(13, weight: .semibold))
                            .foregroundStyle(RoastPalette.darkInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoastPalette.cream, in: RoundedRectangle(cornerRadius: 10))
                    }
                }

                if shopPhotoData != nil {
                    Button(role: .destructive) {
                        shopPhotoData = nil
                        selectedPhotoItem = nil
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(RoastPalette.darkInk)
                            .padding(9)
                            .background(RoastPalette.roastedPeach.opacity(0.7), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .accessibilityLabel("Remove Shop Photo")
                }
            }
        }
    }

    // MARK: - Core Details Section

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("CAFE INFO")

            underlinedField("NAME", placeholder: "e.g. La Cabra East Village", text: $name)

            HStack(spacing: 14) {
                underlinedField("CITY", placeholder: "e.g. New York", text: $city)
                underlinedField("NEIGHBORHOOD", placeholder: "e.g. East Village", text: $neighborhood)
            }

            // Roaster selector + inline quick-add
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("ROASTER")
                        .font(RoastTypography.specLabel(10))
                        .tracking(0.9)
                        .foregroundStyle(RoastPalette.milkyCoffee)
                    Spacer()
                    Button(showingNewRoasterField ? "Pick Existing" : "+ New Roaster") {
                        withAnimation {
                            showingNewRoasterField.toggle()
                            if showingNewRoasterField {
                                selectedRoasterID = nil
                            } else {
                                newRoasterName = ""
                            }
                        }
                    }
                    .font(RoastTypography.specLabel(10))
                    .foregroundStyle(RoastPalette.eucalyptus)
                }

                if showingNewRoasterField || roasters.isEmpty {
                    TextField("e.g. La Cabra, SEY Coffee", text: $newRoasterName)
                        .cafeNotebookLine()
                } else {
                    Picker("Roaster", selection: $selectedRoasterID) {
                        Text("Select roaster…").tag(Optional<UUID>.none)
                        ForEach(roasters) { roaster in
                            Text(roaster.name).tag(Optional(roaster.id))
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(RoastPalette.darkInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    .overlay(alignment: .bottom) {
                        Rectangle().fill(RoastPalette.cardBorder).frame(height: 1)
                    }
                }
            }
        }
    }

    // MARK: - Native Apple MapKit Place Search & Mini-Map

    private var mapSearchSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle("MAP VIEW")
                Spacer()
                Button {
                    pasteAndImportMapsLink()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "link")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("PASTE MAPS LINK")
                            .font(RoastTypography.spaceMono(9, bold: true))
                            .tracking(0.6)
                    }
                    .foregroundStyle(RoastPalette.darkInk)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(RoastPalette.cardBorder, lineWidth: 0.9)
                    )
                }
                .buttonStyle(.plain)
                .disabled(isSearchingPlaces)
            }

            HStack(spacing: 8) {
                TextField("Search cafe or paste Google / Apple Maps link…", text: $placeQuery)
                    .cafeNotebookLine()
                    .onSubmit { runPlaceSearch() }
                    .onChange(of: placeQuery) { _, newValue in
                        if CafeMapService.isMapsLink(newValue) && !isSearchingPlaces {
                            importMapsLink(newValue)
                        }
                    }

                Button {
                    runPlaceSearch()
                } label: {
                    if isSearchingPlaces {
                        ProgressView()
                            .tint(RoastPalette.darkInk)
                            .frame(width: 28, height: 28)
                    } else {
                        Image(systemName: "magnifyingglass")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(RoastPalette.onEucalyptusInk)
                            .frame(width: 32, height: 32)
                            .background(RoastPalette.eucalyptus, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
                .buttonStyle(.plain)
                .disabled(placeQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if !placeMatches.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(placeMatches.prefix(6).enumerated()), id: \.element.id) { idx, match in
                        Button {
                            applyPlaceMatch(match)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(match.name)
                                        .font(RoastTypography.workSans(14, weight: .semibold))
                                        .foregroundStyle(RoastPalette.darkInk)
                                    if !match.subtitle.isEmpty {
                                        Text(match.subtitle)
                                            .font(RoastTypography.workSans(12))
                                            .foregroundStyle(RoastPalette.secondaryText)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer()
                                Image(systemName: "mappin.and.ellipse")
                                    .foregroundStyle(RoastPalette.milkyCoffee)
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 10)
                        }
                        .buttonStyle(.plain)

                        if idx < min(placeMatches.count, 6) - 1 {
                            DottedRule()
                        }
                    }
                }
                .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(RoastPalette.cardBorder, lineWidth: 1)
                )
            }

            if let lat = latitude, let lon = longitude {
                let coord = CLLocationCoordinate2D(latitude: lat, longitude: lon)
                let region = MKCoordinateRegion(
                    center: coord,
                    span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
                )

                ZStack(alignment: .topTrailing) {
                    Map(initialPosition: .region(region), interactionModes: []) {
                        Marker(name.isEmpty ? "Cafe" : name, systemImage: "cup.and.saucer.fill", coordinate: coord)
                            .tint(RoastPalette.milkyCoffee)
                    }
                    .id("\(lat),\(lon)")
                    .frame(height: 136)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(RoastPalette.cardBorder, lineWidth: 1)
                    )

                    Button {
                        latitude = nil
                        longitude = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(RoastPalette.darkInk)
                            .background(RoastPalette.softLinen, in: Circle())
                            .padding(8)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear Map Pin")
                }
            }
        }
    }

    // MARK: - Vibe (+) & Favorite Drink(s) (+)

    private var vibeAndDrinksSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Vibe (+)
            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("VIBE (+)")

                MadLibsFlowLayout(horizontalSpacing: 7, lineSpacing: 7) {
                    ForEach(vibePresets, id: \.self) { preset in
                        let selected = vibes.contains(where: { $0.caseInsensitiveCompare(preset) == .orderedSame })
                        Button {
                            toggleTag(preset, in: &vibes)
                        } label: {
                            Text(preset.uppercased())
                                .font(RoastTypography.specLabel(9.5))
                                .tracking(0.6)
                                .foregroundStyle(selected ? RoastPalette.onEucalyptusInk : RoastPalette.darkInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    selected ? RoastPalette.eucalyptus : RoastPalette.inputSurface,
                                    in: RoundedRectangle(cornerRadius: 6)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(
                                            selected ? RoastPalette.darkInk.opacity(0.35) : RoastPalette.cardBorder,
                                            lineWidth: 0.9
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    // Show custom vibes not in presets
                    ForEach(vibes.filter { v in !vibePresets.contains(where: { $0.caseInsensitiveCompare(v) == .orderedSame }) }, id: \.self) { custom in
                        Button {
                            toggleTag(custom, in: &vibes)
                        } label: {
                            HStack(spacing: 4) {
                                Text(custom.uppercased())
                                    .font(RoastTypography.specLabel(9.5))
                                Image(systemName: "xmark")
                                    .font(.system(size: 8, weight: .bold))
                            }
                            .foregroundStyle(RoastPalette.darkInk)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(RoastPalette.cream, in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    TextField("Add custom vibe…", text: $customVibeText)
                        .cafeNotebookLine()
                        .onSubmit { appendCustomVibe() }

                    Button {
                        appendCustomVibe()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(RoastPalette.eucalyptus)
                    }
                    .disabled(customVibeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }

            // Favorite Drink(s) (+)
            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("FAVORITE DRINK(S) (+)")

                MadLibsFlowLayout(horizontalSpacing: 7, lineSpacing: 7) {
                    ForEach(drinkPresets, id: \.self) { preset in
                        let selected = favoriteDrinks.contains(where: { $0.caseInsensitiveCompare(preset) == .orderedSame })
                        Button {
                            toggleTag(preset, in: &favoriteDrinks)
                        } label: {
                            Text(preset)
                                .font(RoastTypography.workSans(12.5, weight: .medium))
                                .foregroundStyle(RoastPalette.darkInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(
                                    selected ? RoastPalette.cream : RoastPalette.inputSurface,
                                    in: RoundedRectangle(cornerRadius: 6)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(
                                            selected ? RoastPalette.darkInk.opacity(0.35) : RoastPalette.cardBorder,
                                            lineWidth: 0.9
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }

                    ForEach(favoriteDrinks.filter { d in !drinkPresets.contains(where: { $0.caseInsensitiveCompare(d) == .orderedSame }) }, id: \.self) { custom in
                        Button {
                            toggleTag(custom, in: &favoriteDrinks)
                        } label: {
                            HStack(spacing: 4) {
                                Text(custom)
                                    .font(RoastTypography.workSans(12.5, weight: .medium))
                                Image(systemName: "xmark")
                                    .font(.system(size: 8, weight: .bold))
                            }
                            .foregroundStyle(RoastPalette.darkInk)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(RoastPalette.roastedPeach.opacity(0.75), in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    TextField("Add specialty drink…", text: $customDrinkText)
                        .cafeNotebookLine()
                        .onSubmit { appendCustomDrink() }

                    Button {
                        appendCustomDrink()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .foregroundStyle(RoastPalette.eucalyptus)
                    }
                    .disabled(customDrinkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    // MARK: - Multi-Location Metadata

    private var multiLocationSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("LINK TO OTHER LOCATIONS?")

            underlinedField(
                "LOCATION GROUP / BRAND",
                placeholder: "e.g. la-cabra (matches sibling locations)",
                text: $locationGroupID
            )

            if !otherCafesForLinking.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(otherCafesForLinking.prefix(8)) { other in
                            let suggestedGroup = other.locationGroupID.isEmpty
                                ? other.name.lowercased().replacingOccurrences(of: " ", with: "-")
                                : other.locationGroupID
                            let isLinked = !locationGroupID.isEmpty
                                && locationGroupID.caseInsensitiveCompare(suggestedGroup) == .orderedSame

                            Button {
                                if other.locationGroupID.isEmpty {
                                    other.locationGroupID = suggestedGroup
                                }
                                locationGroupID = isLinked ? "" : suggestedGroup
                                Haptics.lightTap()
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: isLinked ? "link.circle.fill" : "link")
                                        .font(.caption2)
                                    Text(other.name)
                                        .font(RoastTypography.workSans(12, weight: .medium))
                                }
                                .foregroundStyle(RoastPalette.darkInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 6)
                                .background(
                                    isLinked ? RoastPalette.eucalyptus : RoastPalette.inputSurface,
                                    in: RoundedRectangle(cornerRadius: 7)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7)
                                        .strokeBorder(RoastPalette.cardBorder, lineWidth: 0.9)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    // MARK: - REVIEW Section (Cafe Mad Libs)

    private var reviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("REVIEW")

            CafeMadLibsEditor(
                cafeName: name,
                feelingNoun: $reviewFeelingNoun,
                atmosphereAdj: $reviewAtmosphereAdj,
                baristaAdj1: $reviewBaristaAdj1,
                baristaAdj2: $reviewBaristaAdj2,
                drinkFreq: $reviewDrinkFreq,
                drinkAdj: $reviewDrinkAdj,
                comeHereVerbPhrase: $reviewComeHereVerbPhrase,
                ratingTier: $ratingTier
            )
        }
    }

    // MARK: - Helpers & Actions

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(RoastTypography.sectionHeading(11))
            .tracking(1.8)
            .foregroundStyle(RoastPalette.milkyCoffee)
    }

    private func underlinedField(_ label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(RoastTypography.specLabel(10))
                .tracking(0.9)
                .foregroundStyle(RoastPalette.milkyCoffee)
            TextField(placeholder, text: text)
                .cafeNotebookLine()
        }
    }

    private func toggleTag(_ tag: String, in list: inout [String]) {
        if let idx = list.firstIndex(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) {
            list.remove(at: idx)
        } else {
            list.append(tag)
        }
        Haptics.lightTap()
    }

    private func appendCustomVibe() {
        let trimmed = customVibeText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !vibes.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            vibes.append(trimmed)
        }
        customVibeText = ""
        Haptics.lightTap()
    }

    private func appendCustomDrink() {
        let trimmed = customDrinkText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !favoriteDrinks.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            favoriteDrinks.append(trimmed)
        }
        customDrinkText = ""
        Haptics.lightTap()
    }

    private func runPlaceSearch() {
        let query = placeQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? [name, city].filter { !$0.isEmpty }.joined(separator: " ")
            : placeQuery
        guard !query.isEmpty else { return }

        if CafeMapService.isMapsLink(query) {
            importMapsLink(query)
            return
        }

        isSearchingPlaces = true
        Task {
            let matches = await CafeMapService.searchPlaces(query: query)
            await MainActor.run {
                placeMatches = matches
                isSearchingPlaces = false
            }
        }
    }

    private func pasteAndImportMapsLink() {
        guard let clipboard = UIPasteboard.general.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !clipboard.isEmpty else {
            return
        }
        if CafeMapService.isMapsLink(clipboard) {
            importMapsLink(clipboard)
        } else {
            placeQuery = clipboard
            runPlaceSearch()
        }
    }

    private func importMapsLink(_ rawLink: String) {
        isSearchingPlaces = true
        Task {
            let match = await CafeMapService.importFromMapsLink(rawLink)
            await MainActor.run {
                isSearchingPlaces = false
                if let match {
                    applyPlaceMatch(match)
                }
            }
        }
    }

    private func applyPlaceMatch(_ match: CafeMapService.PlaceMatch) {
        if !match.name.isEmpty && (name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !isEditing) {
            name = match.name
        }
        if !match.city.isEmpty { city = match.city }
        if !match.neighborhood.isEmpty { neighborhood = match.neighborhood }
        if !match.countryCode.isEmpty { countryCode = match.countryCode }
        if !match.websiteURL.isEmpty { websiteURL = match.websiteURL }
        latitude = match.latitude
        longitude = match.longitude
        placeMatches = []
        placeQuery = ""
        Haptics.mediumTap()
    }

    private func loadInitialValues() {
        guard let cafe = cafeToEdit else { return }
        shopPhotoData = cafe.shopPhotoData
        name = cafe.name
        city = cafe.city
        neighborhood = cafe.neighborhood
        countryCode = cafe.countryCode
        websiteURL = cafe.websiteURL
        latitude = cafe.latitude
        longitude = cafe.longitude
        selectedRoasterID = cafe.roaster?.id
        locationGroupID = cafe.locationGroupID
        vibes = cafe.vibes
        favoriteDrinks = cafe.favoriteDrinks
        ratingTier = cafe.ratingTier
        reviewFeelingNoun = cafe.reviewFeelingNoun
        reviewAtmosphereAdj = cafe.reviewAtmosphereAdj
        reviewBaristaAdj1 = cafe.reviewBaristaAdj1
        reviewBaristaAdj2 = cafe.reviewBaristaAdj2
        reviewDrinkFreq = cafe.reviewDrinkFreq
        reviewDrinkAdj = cafe.reviewDrinkAdj
        reviewComeHereVerbPhrase = cafe.reviewComeHereVerbPhrase
    }

    private func resolveRoaster() -> Roaster? {
        let trimmedNew = newRoasterName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNew.isEmpty {
            if let existing = roasters.first(where: { $0.name.localizedCaseInsensitiveCompare(trimmedNew) == .orderedSame }) {
                existing.hasCoffeeShop = true
                return existing
            }
            let created = Roaster(name: trimmedNew, location: city, hasCoffeeShop: true)
            modelContext.insert(created)
            return created
        }
        if let id = selectedRoasterID {
            let found = roasters.first(where: { $0.id == id })
            found?.hasCoffeeShop = true
            return found
        }
        return nil
    }

    private func saveCafe() {
        appendCustomVibe()
        appendCustomDrink()

        let roaster = resolveRoaster()
        let target: Cafe
        if let existing = cafeToEdit {
            target = existing
        } else {
            target = Cafe()
            modelContext.insert(target)
        }

        target.isUncharted = false
        target.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        target.city = city.trimmingCharacters(in: .whitespacesAndNewlines)
        target.neighborhood = neighborhood.trimmingCharacters(in: .whitespacesAndNewlines)
        target.countryCode = countryCode.uppercased()
        target.websiteURL = websiteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        target.latitude = latitude
        target.longitude = longitude
        target.shopPhotoData = shopPhotoData
        target.roaster = roaster
        target.vibes = vibes
        target.favoriteDrinks = favoriteDrinks
        target.locationGroupID = locationGroupID.trimmingCharacters(in: .whitespacesAndNewlines)

        target.ratingTier = ratingTier
        target.reviewFeelingNoun = reviewFeelingNoun.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewAtmosphereAdj = reviewAtmosphereAdj.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewBaristaAdj1 = reviewBaristaAdj1.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewBaristaAdj2 = reviewBaristaAdj2.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewDrinkFreq = reviewDrinkFreq.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewDrinkAdj = reviewDrinkAdj.trimmingCharacters(in: .whitespacesAndNewlines)
        target.reviewComeHereVerbPhrase = reviewComeHereVerbPhrase.trimmingCharacters(in: .whitespacesAndNewlines)
        target.updatedAt = Date()

        try? modelContext.save()
        Haptics.mediumTap()
        dismiss()
        if upgradingFromUncharted {
            onUpgraded?()
        }
    }
}

private extension View {
    func cafeNotebookLine() -> some View {
        self
            .font(RoastTypography.specValue(15))
            .foregroundStyle(RoastPalette.darkInk)
            .tint(RoastPalette.eucalyptus)
            .padding(.vertical, 7)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(RoastPalette.cardBorder)
                    .frame(height: 1)
            }
    }
}
