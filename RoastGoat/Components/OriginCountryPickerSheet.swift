import SwiftUI

/// Tactile passport-styled searchable coffee-origin picker featuring circular `OriginStampView` postmarks.
struct OriginCountryPickerSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedCountryCode: String
    @State private var searchText = ""
    @State private var showAllOtherCountries = false

    private var results: (coffeeOrigins: [OriginCountry], otherCountries: [OriginCountry]) {
        CountryFlag.searchOrigins(query: searchText)
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Select Origin", showDrawerHandle: true) {
                    if !selectedCountryCode.isEmpty {
                        PassportToolbarButton(title: "Clear") {
                            selectedCountryCode = ""
                            dismiss()
                        }
                    } else {
                        EmptyView()
                    }
                } trailing: {
                    PassportToolbarButton(title: "Done", prominent: true) {
                        dismiss()
                    }
                }

                // Stitched search bar in Work Sans
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(RoastPalette.milkyCoffee)
                    TextField("Search origin, code, or region (e.g. ETH, Huila)…", text: $searchText)
                        .font(RoastTypography.workSans(14.5))
                        .foregroundStyle(RoastPalette.darkInk)
                        .tint(RoastPalette.eucalyptus)
                        .autocorrectionDisabled()
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(RoastPalette.milkyCoffee)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .letterpressCard(swatch: .linen, cornerRadius: 12)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if !results.coffeeOrigins.isEmpty {
                            originSection(
                                title: isSearching ? "COFFEE ORIGINS" : "TOP COFFEE ORIGINS",
                                countries: results.coffeeOrigins
                            )
                        }

                        if isSearching && !results.otherCountries.isEmpty {
                            originSection(title: "OTHER COUNTRIES", countries: results.otherCountries)
                        } else if !isSearching {
                            if showAllOtherCountries {
                                originSection(title: "ALL OTHER COUNTRIES", countries: CountryFlag.otherCountriesSorted())
                            } else {
                                Button {
                                    withAnimation {
                                        showAllOtherCountries = true
                                    }
                                } label: {
                                    HStack {
                                        Text("BROWSE ALL OTHER COUNTRIES")
                                            .font(RoastTypography.spaceMono(10.5, bold: true))
                                            .tracking(0.8)
                                            .foregroundStyle(RoastPalette.milkyCoffee)
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(RoastPalette.milkyCoffee)
                                    }
                                    .padding(14)
                                    .letterpressCard(swatch: .linen, cornerRadius: 14)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if isSearching && results.coffeeOrigins.isEmpty && results.otherCountries.isEmpty {
                            Text("No countries match “\(searchText)”.")
                                .font(RoastTypography.body(14))
                                .foregroundStyle(RoastPalette.placeholderText)
                                .padding(16)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .letterpressCard(swatch: .linen, cornerRadius: 14)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .roastDrawerPresentation(detents: [.medium, .large])
    }

    private func originSection(title: String, countries: [OriginCountry]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(RoastTypography.sectionHeading(10.5))
                .tracking(1.4)
                .foregroundStyle(RoastPalette.milkyCoffee)

            VStack(spacing: 0) {
                ForEach(Array(countries.enumerated()), id: \.element.id) { idx, country in
                    countryRow(country)
                    if idx < countries.count - 1 {
                        DottedRule()
                    }
                }
            }
        }
        .padding(14)
        .letterpressCard(swatch: .linen, cornerRadius: 18)
    }

    private func countryRow(_ country: OriginCountry) -> some View {
        let isSelected = selectedCountryCode.uppercased() == country.code
        return Button {
            selectedCountryCode = country.code
            Haptics.lightTap()
            dismiss()
        } label: {
            HStack(spacing: 12) {
                OriginStampView(
                    countryCode: country.code,
                    ink: isSelected ? RoastPalette.darkInk : RoastPalette.milkyCoffee,
                    size: 40
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(country.name)
                        .font(RoastTypography.workSans(15, weight: .semibold))
                        .foregroundStyle(RoastPalette.darkInk)
                    if let regions = country.famousRegions {
                        Text(regions)
                            .font(RoastTypography.workSans(12))
                            .foregroundStyle(RoastPalette.secondaryText)
                            .lineLimit(1)
                    }
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(RoastPalette.eucalyptus)
                }
            }
            .padding(.vertical, 7)
            .padding(.horizontal, 6)
            .background(
                isSelected ? RoastPalette.cream.opacity(0.55) : Color.clear,
                in: RoundedRectangle(cornerRadius: 8)
            )
        }
        .buttonStyle(.plain)
    }
}
