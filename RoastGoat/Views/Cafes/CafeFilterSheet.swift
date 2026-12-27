import SwiftUI

/// Stackable filter sheet for the Cafes deck (City, Vibe, Roaster, Rating).
struct CafeFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var filter: CafeFilter
    let allCafes: [Cafe]
    let allRoasters: [Roaster]
    let onFilterChanged: () -> Void

    private var availableCities: [String] {
        let cities = Set(
            allCafes
                .map { $0.city.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        )
        return cities.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private var availableVibes: [String] {
        let vibes = Set(
            allCafes
                .flatMap(\.vibes)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                .filter { !$0.isEmpty }
        )
        return vibes.sorted()
    }

    private var sortedRoasters: [Roaster] {
        allRoasters.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PassportSheetHeader(title: "Filter Cafes", showDrawerHandle: true) {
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
                        // Rating
                        filterCard(title: "RATING") {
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

                        // Cities
                        filterCard(title: "CITY") {
                            if availableCities.isEmpty {
                                Text("Log cafes with a city to filter here.")
                                    .font(RoastTypography.body(13.5))
                                    .foregroundStyle(RoastPalette.placeholderText)
                            } else {
                                VStack(spacing: 0) {
                                    ForEach(Array(availableCities.enumerated()), id: \.element) { idx, city in
                                        let selected = filter.cities.contains(city)
                                        Button {
                                            if selected {
                                                filter.cities.remove(city)
                                            } else {
                                                filter.cities.insert(city)
                                            }
                                            Haptics.lightTap()
                                            onFilterChanged()
                                        } label: {
                                            HStack(spacing: 12) {
                                                CityStampView(
                                                    city: city,
                                                    ink: selected ? RoastPalette.darkInk : RoastPalette.milkyCoffee
                                                )
                                                Text(city)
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

                                        if idx < availableCities.count - 1 {
                                            DottedRule()
                                        }
                                    }
                                }
                            }
                        }

                        // Vibes
                        filterCard(title: "VIBE") {
                            if availableVibes.isEmpty {
                                Text("Tag cafes with vibes to filter here.")
                                    .font(RoastTypography.body(13.5))
                                    .foregroundStyle(RoastPalette.placeholderText)
                            } else {
                                MadLibsFlowLayout(horizontalSpacing: 8, lineSpacing: 8) {
                                    ForEach(availableVibes, id: \.self) { vibe in
                                        let selected = filter.vibes.contains(vibe)
                                        Button {
                                            if selected {
                                                filter.vibes.remove(vibe)
                                            } else {
                                                filter.vibes.insert(vibe)
                                            }
                                            Haptics.lightTap()
                                            onFilterChanged()
                                        } label: {
                                            Text(vibe.uppercased())
                                                .font(RoastTypography.specLabel(10))
                                                .tracking(0.6)
                                                .foregroundStyle(RoastPalette.darkInk)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(
                                                    selected ? RoastPalette.eucalyptus : RoastPalette.inputSurface,
                                                    in: RoundedRectangle(cornerRadius: 6)
                                                )
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 6)
                                                        .strokeBorder(
                                                            RoastPalette.darkInk.opacity(selected ? 0.4 : 0.22),
                                                            lineWidth: 0.9
                                                        )
                                                )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }

                        // Roasters
                        if !sortedRoasters.isEmpty {
                            filterCard(title: "ROASTER") {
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
        .roastDrawerPresentation(detents: [.medium, .large])
    }

    private func filterCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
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
