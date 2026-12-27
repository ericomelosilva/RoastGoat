import MapKit
import SwiftData
import SwiftUI
import UIKit

/// Lightweight create/edit sheet for Uncharted (unvisited) cafes:
/// just Name, City – Neighborhood, Apple Maps location pin, optional Roaster,
/// expected vibes, drinks to try, and short wishlist notes.
struct UnchartedEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Roaster.name) private var roasters: [Roaster]

    let cafeToEdit: Cafe?

    @State private var name = ""
    @State private var city = ""
    @State private var neighborhood = ""
    @State private var countryCode = ""
    @State private var websiteURL = ""
    @State private var latitude: Double?
    @State private var longitude: Double?

    @State private var placeQuery = ""
    @State private var placeMatches: [CafeMapService.PlaceMatch] = []
    @State private var isSearchingPlaces = false

    @State private var selectedRoasterID: UUID?
    @State private var vibes: [String] = []
    @State private var favoriteDrinks: [String] = []
    @State private var customDrinkText = ""
    @State private var wishlistNotes = ""

    private let vibePresets = ["sit-in", "take-away", "hang out", "tiny", "sunlit", "bakery", "experimental"]

    init(cafeToEdit: Cafe? = nil) {
        self.cafeToEdit = cafeToEdit
    }

    private var isEditing: Bool { cafeToEdit != nil }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: isEditing ? "Edit Uncharted" : "New Uncharted") {
                    PassportToolbarButton(title: "Cancel") {
                        dismiss()
                    }
                } trailing: {
                    PassportToolbarButton(
                        title: "Save",
                        prominent: true,
                        disabled: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ) {
                        saveUncharted()
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Quick MapKit Place Search + Google/Apple Maps Link Importer
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                sectionTitle("FIND LOCATION")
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
                                    .unchartedNotebookLine()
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
                                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(RoastPalette.cardBorder, lineWidth: 1))
                            }

                            if let lat = latitude, let lon = longitude {
                                let coord = CLLocationCoordinate2D(latitude: lat, longitude: lon)
                                let region = MKCoordinateRegion(
                                    center: coord,
                                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                                )
                                Map(initialPosition: .region(region), interactionModes: []) {
                                    Marker(name.isEmpty ? "Spot" : name, systemImage: "mappin", coordinate: coord)
                                        .tint(RoastPalette.milkyCoffee)
                                }
                                .id("\(lat),\(lon)")
                                .frame(height: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(RoastPalette.cardBorder, lineWidth: 1))
                            }
                        }

                        DottedRule()

                        // Core Basics
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle("BASICS")

                            underlinedField("NAME", placeholder: "e.g. Prolog Coffee Bar", text: $name)

                            HStack(spacing: 14) {
                                underlinedField("CITY", placeholder: "e.g. Copenhagen", text: $city)
                                underlinedField("NEIGHBORHOOD", placeholder: "e.g. Kødbyen", text: $neighborhood)
                            }

                            if !roasters.isEmpty {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("ROASTER (OPTIONAL)")
                                        .font(RoastTypography.specLabel(10))
                                        .tracking(0.9)
                                        .foregroundStyle(RoastPalette.milkyCoffee)
                                    Picker("Roaster", selection: $selectedRoasterID) {
                                        Text("None").tag(Optional<UUID>.none)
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

                        DottedRule()

                        // Optional Vibes & Drinks to try
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle("ON THE RADAR")

                            MadLibsFlowLayout(horizontalSpacing: 7, lineSpacing: 7) {
                                ForEach(vibePresets, id: \.self) { preset in
                                    let selected = vibes.contains(where: { $0.caseInsensitiveCompare(preset) == .orderedSame })
                                    Button {
                                        toggleTag(preset, in: &vibes)
                                    } label: {
                                        Text(preset.uppercased())
                                            .font(RoastTypography.specLabel(9.5))
                                            .foregroundStyle(RoastPalette.darkInk)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 5)
                                            .background(
                                                selected ? RoastPalette.eucalyptus : RoastPalette.inputSurface,
                                                in: RoundedRectangle(cornerRadius: 6)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 6)
                                                    .strokeBorder(RoastPalette.cardBorder, lineWidth: 0.9)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("DRINKS TO TRY")
                                    .font(RoastTypography.specLabel(10))
                                    .tracking(0.9)
                                    .foregroundStyle(RoastPalette.milkyCoffee)

                                if !favoriteDrinks.isEmpty {
                                    MadLibsFlowLayout(horizontalSpacing: 6, lineSpacing: 6) {
                                        ForEach(favoriteDrinks, id: \.self) { drink in
                                            Button {
                                                toggleTag(drink, in: &favoriteDrinks)
                                            } label: {
                                                HStack(spacing: 4) {
                                                    Text(drink)
                                                        .font(RoastTypography.workSans(12.5, weight: .medium))
                                                    Image(systemName: "xmark")
                                                        .font(.system(size: 8, weight: .bold))
                                                }
                                                .foregroundStyle(RoastPalette.darkInk)
                                                .padding(.horizontal, 9)
                                                .padding(.vertical, 5)
                                                .background(RoastPalette.cream, in: RoundedRectangle(cornerRadius: 6))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }

                                HStack(spacing: 8) {
                                    TextField("e.g. Gesha pour over, cardamom bun…", text: $customDrinkText)
                                        .unchartedNotebookLine()
                                        .onSubmit { appendDrink() }
                                    Button {
                                        appendDrink()
                                    } label: {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(RoastPalette.eucalyptus)
                                    }
                                    .disabled(customDrinkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("NOTES")
                                    .font(RoastTypography.specLabel(10))
                                    .tracking(0.9)
                                    .foregroundStyle(RoastPalette.milkyCoffee)
                                TextField("Who recommended it, hours, must-try notes…", text: $wishlistNotes, axis: .vertical)
                                    .lineLimit(2...5)
                                    .font(RoastTypography.madLibsProse(14))
                                    .foregroundStyle(RoastPalette.darkInk)
                                    .padding(10)
                                    .background(RoastPalette.inputSurface, in: RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(RoastPalette.cardBorder, lineWidth: 1))
                            }
                        }
                    }
                    .padding(20)
                    .letterpressCard(swatch: .linen, cornerRadius: 24)
                    .shadow(color: RoastPalette.darkInk.opacity(0.14), radius: 14, y: 6)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear(perform: loadInitialValues)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(RoastTypography.sectionHeading(11))
            .tracking(1.6)
            .foregroundStyle(RoastPalette.milkyCoffee)
    }

    private func underlinedField(_ label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(RoastTypography.specLabel(10))
                .tracking(0.9)
                .foregroundStyle(RoastPalette.milkyCoffee)
            TextField(placeholder, text: text)
                .unchartedNotebookLine()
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

    private func appendDrink() {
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
        if !match.name.isEmpty && (name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || cafeToEdit == nil) {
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
        name = cafe.name
        city = cafe.city
        neighborhood = cafe.neighborhood
        countryCode = cafe.countryCode
        websiteURL = cafe.websiteURL
        latitude = cafe.latitude
        longitude = cafe.longitude
        selectedRoasterID = cafe.roaster?.id
        vibes = cafe.vibes
        favoriteDrinks = cafe.favoriteDrinks
        wishlistNotes = cafe.wishlistNotes
    }

    private func saveUncharted() {
        appendDrink()
        let target: Cafe
        if let existing = cafeToEdit {
            target = existing
        } else {
            target = Cafe(isUncharted: true)
            modelContext.insert(target)
        }

        target.isUncharted = true
        target.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        target.city = city.trimmingCharacters(in: .whitespacesAndNewlines)
        target.neighborhood = neighborhood.trimmingCharacters(in: .whitespacesAndNewlines)
        target.countryCode = countryCode.uppercased()
        target.websiteURL = websiteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        target.latitude = latitude
        target.longitude = longitude
        target.roaster = selectedRoasterID.flatMap { id in roasters.first(where: { $0.id == id }) }
        target.vibes = vibes
        target.favoriteDrinks = favoriteDrinks
        target.wishlistNotes = wishlistNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        target.updatedAt = Date()

        try? modelContext.save()
        Haptics.mediumTap()
        dismiss()
    }
}

private extension View {
    func unchartedNotebookLine() -> some View {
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
