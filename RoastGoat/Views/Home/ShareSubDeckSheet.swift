import SwiftData
import SwiftUI
import UIKit

/// Macro Sub-Deck Share screen: pick any City, Origin Country, Origin Region, Roaster,
/// Uncharted list, or active filtered deck, preview the rendered guide card live, and share it.
struct ShareSubDeckSheet: View {
    enum Scope: String, CaseIterable, Identifiable {
        case current = "CURRENT"
        case city = "CITY"
        case origin = "ORIGIN"
        case region = "REGION"
        case roaster = "ROASTER"
        case uncharted = "UNCHARTED"

        var id: String { rawValue }
    }

    @Environment(\.dismiss) private var dismiss

    /// Optional pre-built collection (e.g. opened directly from a Roaster Profile or active filter chip).
    let fixedCollection: SubDeckCollection?
    let currentDeckCollection: SubDeckCollection?
    let allBeans: [Bean]
    let allCafes: [Cafe]
    let allRoasters: [Roaster]

    @State private var selectedScope: Scope = .current
    @State private var selectedCity: String = ""
    @State private var selectedCountryCode: String = ""
    @State private var selectedRegionKey: String = ""
    @State private var selectedRoasterID: UUID?
    @State private var renderedShareImage: UIImage?

    init(
        fixedCollection: SubDeckCollection? = nil,
        currentDeckCollection: SubDeckCollection? = nil,
        allBeans: [Bean] = [],
        allCafes: [Cafe] = [],
        allRoasters: [Roaster] = []
    ) {
        self.fixedCollection = fixedCollection
        self.currentDeckCollection = currentDeckCollection
        self.allBeans = allBeans
        self.allCafes = allCafes
        self.allRoasters = allRoasters
    }

    private var visitedCafes: [Cafe] {
        allCafes.filter { !$0.isUncharted }
    }

    private var unchartedCafes: [Cafe] {
        allCafes.filter { $0.isUncharted }
    }

    private var availableCities: [String] {
        Array(Set(visitedCafes.map { $0.city.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private var availableOrigins: [String] {
        Array(Set(allBeans.map { $0.originCountryCode.uppercased() }.filter { !$0.isEmpty }))
            .sorted { CountryFlag.countryName(for: $0) < CountryFlag.countryName(for: $1) }
    }

    private struct RegionOption: Identifiable, Hashable {
        let region: String
        let countryCode: String
        var id: String { "\(region.lowercased())|\(countryCode.uppercased())" }
        var label: String {
            countryCode.isEmpty ? region : "\(region), \(countryCode.uppercased())"
        }
    }

    private var availableRegions: [RegionOption] {
        var seen: [String: RegionOption] = [:]
        for bean in allBeans {
            let trimmed = bean.originRegion.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let key = trimmed.lowercased()
            if seen[key] == nil {
                seen[key] = RegionOption(region: trimmed, countryCode: bean.originCountryCode.uppercased())
            }
        }
        return seen.values.sorted { $0.region.localizedCaseInsensitiveCompare($1.region) == .orderedAscending }
    }

    private var availableRoasters: [Roaster] {
        allRoasters
            .filter { !$0.sortedBeans.isEmpty || !$0.sortedCafes.isEmpty }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var availableScopes: [Scope] {
        var scopes: [Scope] = []
        if currentDeckCollection != nil { scopes.append(.current) }
        if !availableCities.isEmpty { scopes.append(.city) }
        if !availableOrigins.isEmpty { scopes.append(.origin) }
        if !availableRegions.isEmpty { scopes.append(.region) }
        if !availableRoasters.isEmpty { scopes.append(.roaster) }
        if !unchartedCafes.isEmpty { scopes.append(.uncharted) }
        return scopes
    }

    private var activeCollection: SubDeckCollection? {
        if let fixedCollection { return fixedCollection }
        switch selectedScope {
        case .current:
            return currentDeckCollection
        case .city:
            let city = selectedCity.isEmpty ? (availableCities.first ?? "") : selectedCity
            guard !city.isEmpty else { return nil }
            return SubDeckCollection.forCity(city, cafes: visitedCafes)
        case .origin:
            let code = selectedCountryCode.isEmpty ? (availableOrigins.first ?? "") : selectedCountryCode
            guard !code.isEmpty else { return nil }
            return SubDeckCollection.forOriginCountry(code, beans: allBeans)
        case .region:
            let option = availableRegions.first(where: { $0.id == selectedRegionKey }) ?? availableRegions.first
            guard let option else { return nil }
            return SubDeckCollection.forOriginRegion(option.region, countryCode: option.countryCode, beans: allBeans)
        case .roaster:
            let roaster = availableRoasters.first(where: { $0.id == selectedRoasterID }) ?? availableRoasters.first
            guard let roaster else { return nil }
            return SubDeckCollection.forRoaster(roaster)
        case .uncharted:
            return SubDeckCollection.forFilteredCafes(
                unchartedCafes,
                filter: CafeFilter(),
                roasters: allRoasters,
                isUncharted: true
            )
        }
    }

    private var renderTriggerKey: String {
        let paletteID = RoastThemeStore.shared.activePalette.id
        if let fixed = fixedCollection {
            return "\(paletteID)|fixed|\(fixed.title)|\(fixed.entries.count)"
        }
        return "\(paletteID)|\(selectedScope.rawValue)|\(selectedCity)|\(selectedCountryCode)|\(selectedRegionKey)|\(selectedRoasterID?.uuidString ?? "")"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Share Sub-Deck") {
                    PassportToolbarButton(title: "Done") {
                        dismiss()
                    }
                } trailing: {
                    if let collection = activeCollection, let uiImage = renderedShareImage {
                        let image = Image(uiImage: uiImage)
                        ShareLink(
                            item: image,
                            subject: Text("\(collection.title) — Roast Goat"),
                            message: Text(collection.plainTextSummary),
                            preview: SharePreview("\(collection.title) (\(collection.subtitle))", image: image)
                        ) {
                            HStack(spacing: 4) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 10.5, weight: .bold))
                                Text("SHARE")
                                    .font(RoastTypography.spaceMono(11, bold: true))
                                    .tracking(0.8)
                            }
                            .foregroundStyle(RoastPalette.onEucalyptusInk)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(RoastPalette.eucalyptus, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .strokeBorder(RoastPalette.onEucalyptusInk.opacity(0.28), lineWidth: 0.9)
                            )
                        }
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if fixedCollection == nil && !availableScopes.isEmpty {
                            scopePickerSection
                        }

                        if let collection = activeCollection {
                            // Live scaled preview of the shareable editorial guide card
                            HStack {
                                Spacer(minLength: 0)
                                ShareableSubDeckView(collection: collection)
                                    .scaleEffect(0.88, anchor: .top)
                                    .frame(width: 390 * 0.88)
                                    .shadow(color: RoastPalette.darkInk.opacity(0.16), radius: 14, y: 7)
                                Spacer(minLength: 0)
                            }
                            .padding(.top, 4)

                            if let uiImage = renderedShareImage {
                                let image = Image(uiImage: uiImage)
                                ShareLink(
                                    item: image,
                                    subject: Text("\(collection.title) — Roast Goat"),
                                    message: Text(collection.plainTextSummary),
                                    preview: SharePreview("\(collection.title) (\(collection.subtitle))", image: image)
                                ) {
                                    Label("SHARE GUIDE CARD", systemImage: "square.and.arrow.up")
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(RoastPrimaryButtonStyle())
                                .padding(.horizontal, 16)
                            }
                        } else {
                            VStack(spacing: 10) {
                                Text("NOTHING TO SHARE YET")
                                    .font(RoastTypography.cardTitle(16))
                                    .foregroundStyle(RoastPalette.darkInk)
                                Text("Log a few roasts or cafes first, then share curated guides by city, origin, region, or roaster.")
                                    .font(RoastTypography.body(14))
                                    .foregroundStyle(RoastPalette.secondaryText)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(24)
                            .frame(maxWidth: .infinity)
                            .letterpressCard(swatch: .linen, cornerRadius: 18)
                            .padding(.horizontal, 16)
                        }
                    }
                    .padding(.vertical, 14)
                    .padding(.bottom, 32)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                initializeDefaults()
                refreshRenderedImage()
            }
            .onChange(of: renderTriggerKey) { _, _ in
                refreshRenderedImage()
            }
        }
    }

    // MARK: - Scope & Target Picker

    private var scopePickerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(availableScopes) { scope in
                        let selected = selectedScope == scope
                        Button {
                            selectedScope = scope
                            Haptics.lightTap()
                        } label: {
                            Text(scope.rawValue)
                                .font(RoastTypography.spaceMono(10, bold: selected))
                                .tracking(0.8)
                                .foregroundStyle(selected ? RoastPalette.darkInk : RoastPalette.secondaryText)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background(
                                    selected ? RoastPalette.tabFill : RoastPalette.softLinen,
                                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(
                                            selected ? RoastPalette.darkInk.opacity(0.35) : RoastPalette.cardBorder,
                                            lineWidth: selected ? 1.1 : 0.85
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }

            // Secondary selector row for picking the specific City / Origin / Region / Roaster
            targetSelectorRow
        }
    }

    @ViewBuilder
    private var targetSelectorRow: some View {
        switch selectedScope {
        case .current, .uncharted:
            EmptyView()

        case .city:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(availableCities, id: \.self) { city in
                        let active = (selectedCity.isEmpty ? availableCities.first : selectedCity) == city
                        targetChip(title: city, active: active) {
                            selectedCity = city
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

        case .origin:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(availableOrigins, id: \.self) { code in
                        let active = (selectedCountryCode.isEmpty ? availableOrigins.first : selectedCountryCode) == code
                        targetChip(title: CountryFlag.countryName(for: code), active: active) {
                            selectedCountryCode = code
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

        case .region:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(availableRegions) { option in
                        let active = (selectedRegionKey.isEmpty ? availableRegions.first?.id : selectedRegionKey) == option.id
                        targetChip(title: option.label, active: active) {
                            selectedRegionKey = option.id
                        }
                    }
                }
                .padding(.horizontal, 16)
            }

        case .roaster:
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(availableRoasters) { roaster in
                        let active = (selectedRoasterID ?? availableRoasters.first?.id) == roaster.id
                        targetChip(title: roaster.name, active: active) {
                            selectedRoasterID = roaster.id
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func targetChip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Haptics.lightTap()
        } label: {
            Text(title)
                .font(RoastTypography.workSans(12.5, weight: active ? .semibold : .medium))
                .foregroundStyle(active ? RoastPalette.onMilkyCoffeeInk : RoastPalette.darkInk)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(
                    active ? RoastPalette.milkyCoffee : RoastPalette.inputSurface,
                    in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(RoastPalette.darkInk.opacity(active ? 0.25 : 0.16), lineWidth: 0.85)
                )
        }
        .buttonStyle(.plain)
    }

    private func initializeDefaults() {
        if let firstScope = availableScopes.first, !availableScopes.contains(selectedScope) {
            selectedScope = firstScope
        }
        if selectedCity.isEmpty { selectedCity = availableCities.first ?? "" }
        if selectedCountryCode.isEmpty { selectedCountryCode = availableOrigins.first ?? "" }
        if selectedRegionKey.isEmpty { selectedRegionKey = availableRegions.first?.id ?? "" }
        if selectedRoasterID == nil { selectedRoasterID = availableRoasters.first?.id }
    }

    @MainActor
    private func refreshRenderedImage() {
        guard let collection = activeCollection else {
            renderedShareImage = nil
            return
        }
        renderedShareImage = ShareableSubDeckView.renderImage(for: collection)
    }
}
