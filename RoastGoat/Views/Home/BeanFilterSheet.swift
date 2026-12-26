import SwiftUI

/// Tactile passport-styled stackable filter sheet (zero default Apple List chrome).
struct BeanFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var filter: BeanFilter
    let allBeans: [Bean]
    let allRoasters: [Roaster]
    let onFilterChanged: () -> Void

    private var availableOrigins: [(code: String, name: String)] {
        let codes = Set(allBeans.map { $0.originCountryCode.uppercased() }.filter { !$0.isEmpty })
        return codes
            .map { code in
                (code: code, name: CountryFlag.countryName(for: code))
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private var sortedRoasters: [Roaster] {
        allRoasters.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Filter Roasts") {
                    if filter.isActive {
                        PassportToolbarButton(title: "Reset") {
                            filter.clearAll()
                            onFilterChanged()
                        }
                    } else {
                        EmptyView()
                    }
                } trailing: {
                    PassportToolbarButton(title: "Done", prominent: true) {
                        dismiss()
                    }
                }

                ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Rating Stamp Filter
                    passportFilterCard(title: "RATING STAMP") {
                        HStack(spacing: 6) {
                            ForEach(RatingTier.allCases) { tier in
                                let selected = filter.ratings.contains(tier)
                                Button {
                                    if selected {
                                        filter.ratings.remove(tier)
                                    } else {
                                        filter.ratings.insert(tier)
                                    }
                                    Haptics.lightTap()
                                    onFilterChanged()
                                } label: {
                                    Text(tier.label)
                                        .font(RoastTypography.spaceMono(10.5, bold: true))
                                        .tracking(0.6)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .foregroundStyle(
                                            selected ? RoastCardTheme.ratingForeground(for: tier) : RoastPalette.darkInk
                                        )
                                        .background(
                                            RoundedRectangle(cornerRadius: 7)
                                                .fill(selected ? RoastCardTheme.ratingBackground(for: tier) : RoastPalette.inputSurface)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7)
                                                .strokeBorder(
                                                    RoastPalette.darkInk.opacity(selected ? 0.45 : 0.22),
                                                    style: StrokeStyle(lineWidth: 0.9, dash: selected ? [] : [3, 2])
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Origin Stamp Filter
                    passportFilterCard(title: "ORIGIN POSTMARKS (STACKABLE)") {
                        if availableOrigins.isEmpty {
                            Text("Log beans with an origin country to filter here.")
                                .font(RoastTypography.body(13.5))
                                .foregroundStyle(RoastPalette.placeholderText)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(availableOrigins.enumerated()), id: \.element.code) { idx, origin in
                                    let selected = filter.originCountryCodes.contains(origin.code)
                                    Button {
                                        if selected {
                                            filter.originCountryCodes.remove(origin.code)
                                        } else {
                                            filter.originCountryCodes.insert(origin.code)
                                        }
                                        Haptics.lightTap()
                                        onFilterChanged()
                                    } label: {
                                        HStack(spacing: 12) {
                                            OriginStampView(
                                                countryCode: origin.code,
                                                ink: selected ? RoastPalette.darkInk : RoastPalette.milkyCoffee,
                                                size: 36
                                            )
                                            Text(origin.name)
                                                .font(RoastTypography.workSans(15, weight: selected ? .semibold : .regular))
                                                .foregroundStyle(RoastPalette.darkInk)
                                            Spacer()
                                            stampCheckmark(selected: selected)
                                        }
                                        .padding(.vertical, 8)
                                        .padding(.horizontal, 6)
                                        .background(
                                            selected ? RoastPalette.cream.opacity(0.45) : Color.clear,
                                            in: RoundedRectangle(cornerRadius: 8)
                                        )
                                    }
                                    .buttonStyle(.plain)

                                    if idx < availableOrigins.count - 1 {
                                        DottedRule()
                                    }
                                }
                            }
                        }
                    }

                    // Roaster Stamp Filter
                    passportFilterCard(title: "ROASTERS (STACKABLE)") {
                        if sortedRoasters.isEmpty {
                            Text("No roasters logged yet.")
                                .font(RoastTypography.body(13.5))
                                .foregroundStyle(RoastPalette.placeholderText)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(sortedRoasters.enumerated()), id: \.element.id) { idx, roaster in
                                    let selected = filter.roasterIDs.contains(roaster.id)
                                    Button {
                                        if selected {
                                            filter.roasterIDs.remove(roaster.id)
                                        } else {
                                            filter.roasterIDs.insert(roaster.id)
                                        }
                                        Haptics.lightTap()
                                        onFilterChanged()
                                    } label: {
                                        HStack {
                                            Text(roaster.name)
                                                .font(RoastTypography.workSans(15, weight: selected ? .semibold : .regular))
                                                .foregroundStyle(RoastPalette.darkInk)
                                            Spacer()
                                            stampCheckmark(selected: selected)
                                        }
                                        .padding(.vertical, 10)
                                        .padding(.horizontal, 6)
                                        .background(
                                            selected ? RoastPalette.cream.opacity(0.45) : Color.clear,
                                            in: RoundedRectangle(cornerRadius: 8)
                                        )
                                    }
                                    .buttonStyle(.plain)

                                    if idx < sortedRoasters.count - 1 {
                                        DottedRule()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
                }
            }
            .background(PassportPaperBackground())
            .toolbar(.hidden, for: .navigationBar)
        }
        .presentationDetents([.medium, .large])
    }

    private func passportFilterCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(RoastTypography.sectionHeading(10.5))
                .tracking(1.4)
                .foregroundStyle(RoastPalette.milkyCoffee)

            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .letterpressCard(swatch: .linen, cornerRadius: 18)
    }

    private func stampCheckmark(selected: Bool) -> some View {
        ZStack {
            Circle()
                .fill(selected ? RoastPalette.eucalyptus : Color.clear)
            Circle()
                .strokeBorder(
                    selected ? RoastPalette.darkInk.opacity(0.45) : RoastPalette.darkInk.opacity(0.25),
                    style: StrokeStyle(lineWidth: 1, dash: selected ? [] : [2.5, 2])
                )
            if selected {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(RoastPalette.darkInk)
            }
        }
        .frame(width: 22, height: 22)
    }
}
