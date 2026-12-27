import SwiftUI
import UIKit

/// Macro-level slice of a user's coffee journal (a City, Origin Country/Region, Roaster,
/// Uncharted wishlist, or any filtered sub-deck) ready to render and share as a curated guide card.
struct SubDeckCollection: Identifiable {
    enum StampKind {
        case origin(countryCode: String)
        case city(name: String, countryCode: String)
        case monogram(String)
    }

    struct Entry: Identifiable {
        let id: UUID
        let title: String
        let subtitle: String
        let detail: String
        let rating: RatingTier?
        let kindTag: String
    }

    let id = UUID()
    let categoryLabel: String
    let title: String
    let subtitle: String
    let notes: String?
    let stampKind: StampKind
    let entries: [Entry]

    var plainTextSummary: String {
        var lines: [String] = ["\(title.uppercased()) — \(categoryLabel) (\(subtitle))"]
        if let notes, !notes.isEmpty {
            lines.append(notes)
        }
        lines.append("")
        for entry in entries {
            let ratingPart = entry.rating.map { " [\($0.label)]" } ?? ""
            let subPart = entry.subtitle.isEmpty ? "" : " · \(entry.subtitle)"
            lines.append("• \(entry.title)\(subPart)\(ratingPart)")
            if !entry.detail.isEmpty {
                lines.append("  \(entry.detail)")
            }
        }
        lines.append("")
        lines.append("Shared from Roast Goat")
        return lines.joined(separator: "\n")
    }

    // MARK: - Builders

    static func forCity(_ city: String, cafes: [Cafe], isUncharted: Bool = false) -> SubDeckCollection {
        let matching = cafes.filter {
            $0.city.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(city) == .orderedSame
        }
        let sorted = matching.sorted {
            ($0.ratingTier?.rank ?? -1) > ($1.ratingTier?.rank ?? -1)
        }
        let countryCode = sorted.first(where: { !$0.countryCode.isEmpty })?.countryCode ?? ""
        let noun = isUncharted ? (sorted.count == 1 ? "SPOT" : "SPOTS") : (sorted.count == 1 ? "CAFE" : "CAFES")
        return SubDeckCollection(
            categoryLabel: isUncharted ? "UNCHARTED CITY LIST" : "CITY COFFEE GUIDE",
            title: city,
            subtitle: String(format: "%02d %@", sorted.count, noun),
            notes: nil,
            stampKind: .city(name: city, countryCode: countryCode),
            entries: sorted.map(entry(from:))
        )
    }

    static func forOriginCountry(_ countryCode: String, beans: [Bean]) -> SubDeckCollection {
        let code = countryCode.uppercased()
        let matching = beans.filter { $0.originCountryCode.uppercased() == code }
        let sorted = matching.sorted {
            ($0.ratingTier?.rank ?? -1) > ($1.ratingTier?.rank ?? -1)
        }
        let countryName = CountryFlag.countryName(for: code)
        let noun = sorted.count == 1 ? "ROAST" : "ROASTS"
        return SubDeckCollection(
            categoryLabel: "ORIGIN GUIDE",
            title: countryName.isEmpty ? code : countryName,
            subtitle: String(format: "%02d %@", sorted.count, noun),
            notes: nil,
            stampKind: .origin(countryCode: code),
            entries: sorted.map(entry(from:))
        )
    }

    static func forOriginRegion(_ region: String, countryCode: String, beans: [Bean]) -> SubDeckCollection {
        let matching = beans.filter {
            $0.originRegion.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(region) == .orderedSame
        }
        let sorted = matching.sorted {
            ($0.ratingTier?.rank ?? -1) > ($1.ratingTier?.rank ?? -1)
        }
        let code = countryCode.isEmpty ? (sorted.first?.originCountryCode ?? "") : countryCode
        let countryName = code.isEmpty ? "" : CountryFlag.countryName(for: code)
        let noun = sorted.count == 1 ? "ROAST" : "ROASTS"
        let sub = countryName.isEmpty
            ? String(format: "%02d %@", sorted.count, noun)
            : "\(countryName.uppercased()) · " + String(format: "%02d %@", sorted.count, noun)

        return SubDeckCollection(
            categoryLabel: "REGION GUIDE",
            title: region,
            subtitle: sub,
            notes: nil,
            stampKind: code.isEmpty ? .monogram(region) : .origin(countryCode: code),
            entries: sorted.map(entry(from:))
        )
    }

    static func forRoaster(_ roaster: Roaster) -> SubDeckCollection {
        let beans = roaster.sortedBeans
        let visitedCafes = roaster.sortedCafes.filter { !$0.isUncharted }
        var parts: [String] = []
        if !beans.isEmpty {
            parts.append(String(format: "%02d %@", beans.count, beans.count == 1 ? "ROAST" : "ROASTS"))
        }
        if !visitedCafes.isEmpty {
            parts.append(String(format: "%02d %@", visitedCafes.count, visitedCafes.count == 1 ? "CAFE" : "CAFES"))
        }
        if parts.isEmpty {
            parts.append("ROASTER PROFILE")
        }
        let storySnippet = roaster.story.trimmingCharacters(in: .whitespacesAndNewlines)
        let locationSuffix = roaster.location.trimmingCharacters(in: .whitespacesAndNewlines)
        let subtitle = locationSuffix.isEmpty
            ? parts.joined(separator: " · ")
            : "\(locationSuffix.uppercased()) · \(parts.joined(separator: " · "))"

        let entries = beans.map(entry(from:)) + visitedCafes.map(entry(from:))
        return SubDeckCollection(
            categoryLabel: "ROASTER GUIDE",
            title: roaster.name.isEmpty ? "Untitled Roaster" : roaster.name,
            subtitle: subtitle,
            notes: storySnippet.isEmpty ? nil : storySnippet,
            stampKind: .monogram(roaster.name),
            entries: entries
        )
    }

    static func forFilteredBeans(_ beans: [Bean], filter: BeanFilter, roasters: [Roaster]) -> SubDeckCollection {
        // If filtered cleanly to a single country or single roaster, use its specialized header
        if filter.originCountryCodes.count == 1 && filter.roasterIDs.isEmpty && filter.ratings.isEmpty,
           let code = filter.originCountryCodes.first {
            return forOriginCountry(code, beans: beans)
        }
        if filter.roasterIDs.count == 1 && filter.originCountryCodes.isEmpty && filter.ratings.isEmpty,
           let roasterID = filter.roasterIDs.first,
           let roaster = roasters.first(where: { $0.id == roasterID }) {
            return forRoaster(roaster)
        }

        var tags: [String] = []
        for code in filter.originCountryCodes.sorted() {
            tags.append(CountryFlag.countryName(for: code))
        }
        for roaster in roasters where filter.roasterIDs.contains(roaster.id) {
            tags.append(roaster.name)
        }
        for tier in RatingTier.allCases where filter.ratings.contains(tier) {
            tags.append(tier.label)
        }

        let title = tags.isEmpty ? "Roasts + Recipes" : tags.prefix(2).joined(separator: " · ")
        let noun = beans.count == 1 ? "ROAST" : "ROASTS"
        let firstCode = filter.originCountryCodes.first ?? beans.first(where: { !$0.originCountryCode.isEmpty })?.originCountryCode ?? ""
        return SubDeckCollection(
            categoryLabel: filter.isActive ? "CURATED ROAST DECK" : "ROAST DECK",
            title: title,
            subtitle: String(format: "%02d %@", beans.count, noun),
            notes: nil,
            stampKind: firstCode.isEmpty ? .monogram("RG") : .origin(countryCode: firstCode),
            entries: beans.map(entry(from:))
        )
    }

    static func forFilteredCafes(
        _ cafes: [Cafe],
        filter: CafeFilter,
        roasters: [Roaster],
        isUncharted: Bool
    ) -> SubDeckCollection {
        if filter.cities.count == 1 && filter.vibes.isEmpty && filter.roasterIDs.isEmpty && filter.ratings.isEmpty,
           let city = filter.cities.first {
            return forCity(city, cafes: cafes, isUncharted: isUncharted)
        }

        var tags: [String] = []
        tags.append(contentsOf: filter.cities.sorted())
        tags.append(contentsOf: filter.vibes.sorted().map(\.capitalized))
        for roaster in roasters where filter.roasterIDs.contains(roaster.id) {
            tags.append(roaster.name)
        }
        for tier in RatingTier.allCases where filter.ratings.contains(tier) {
            tags.append(tier.label)
        }

        let defaultTitle = isUncharted ? "Uncharted Cafes" : "Cafe Guide"
        let title = tags.isEmpty ? defaultTitle : tags.prefix(2).joined(separator: " · ")
        let noun = isUncharted ? (cafes.count == 1 ? "SPOT" : "SPOTS") : (cafes.count == 1 ? "CAFE" : "CAFES")
        let firstCity = filter.cities.first ?? cafes.first(where: { !$0.city.isEmpty })?.city ?? ""
        let firstCountry = cafes.first(where: { !$0.countryCode.isEmpty })?.countryCode ?? ""

        return SubDeckCollection(
            categoryLabel: isUncharted ? "UNCHARTED WISHLIST" : (filter.isActive ? "CURATED CAFE GUIDE" : "CAFE DECK"),
            title: title,
            subtitle: String(format: "%02d %@", cafes.count, noun),
            notes: nil,
            stampKind: firstCity.isEmpty ? .monogram(isUncharted ? "UN" : "CF") : .city(name: firstCity, countryCode: firstCountry),
            entries: cafes.map(entry(from:))
        )
    }

    // MARK: - Entry Mapping

    private static func entry(from bean: Bean) -> Entry {
        var subParts: [String] = []
        if let roasterName = bean.roaster?.name, !roasterName.isEmpty {
            subParts.append(roasterName)
        }
        if !bean.originDisplay.isEmpty {
            subParts.append(bean.originDisplay)
        }
        if !bean.process.isEmpty {
            subParts.append(bean.process)
        }

        var detailParts: [String] = []
        if !bean.tastingNotes.isEmpty {
            detailParts.append(bean.tastingNotes)
        } else if !bean.brewMethod.isEmpty {
            detailParts.append(bean.brewMethod.capitalized)
        }

        return Entry(
            id: bean.id,
            title: bean.name.isEmpty ? "Untitled Roast" : bean.name,
            subtitle: subParts.joined(separator: " · "),
            detail: detailParts.joined(separator: " · "),
            rating: bean.ratingTier,
            kindTag: "ROAST"
        )
    }

    private static func entry(from cafe: Cafe) -> Entry {
        var subParts: [String] = []
        if !cafe.cityNeighborhoodDisplay.isEmpty {
            subParts.append(cafe.cityNeighborhoodDisplay)
        }
        if let roasterName = cafe.roaster?.name, !roasterName.isEmpty {
            subParts.append(roasterName)
        }

        var detailParts: [String] = []
        if !cafe.vibes.isEmpty {
            detailParts.append(cafe.vibes.prefix(3).joined(separator: ", "))
        }
        if !cafe.favoriteDrinks.isEmpty {
            detailParts.append("Drinks: " + cafe.favoriteDrinks.prefix(2).joined(separator: ", "))
        } else if cafe.isUncharted && !cafe.wishlistNotes.isEmpty {
            detailParts.append(cafe.wishlistNotes)
        }

        return Entry(
            id: cafe.id,
            title: cafe.name.isEmpty ? "Untitled Cafe" : cafe.name,
            subtitle: subParts.joined(separator: " · "),
            detail: detailParts.joined(separator: " · "),
            rating: cafe.isUncharted ? nil : cafe.ratingTier,
            kindTag: cafe.isUncharted ? "UNCHARTED" : "CAFE"
        )
    }
}

/// Editorial stationery guide card rendering a macro sub-deck (City, Origin, Region, Roaster, or Filtered Deck)
/// on-device via SwiftUI `ImageRenderer` for instant sharing.
struct ShareableSubDeckView: View {
    let collection: SubDeckCollection
    var maxVisibleEntries: Int = 10

    private var visibleEntries: [SubDeckCollection.Entry] {
        Array(collection.entries.prefix(maxVisibleEntries))
    }

    private var overflowCount: Int {
        max(0, collection.entries.count - maxVisibleEntries)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header + Stamp
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(collection.categoryLabel)
                        .font(RoastTypography.sectionHeading(9.5))
                        .tracking(1.5)
                        .foregroundStyle(RoastCardSwatch.linen.accentInk)

                    Text(collection.title)
                        .font(RoastTypography.cardTitle(22))
                        .foregroundStyle(RoastPalette.darkInk)
                        .lineLimit(2)

                    Text(collection.subtitle)
                        .font(RoastTypography.spaceMono(10, bold: false))
                        .tracking(0.8)
                        .foregroundStyle(RoastPalette.secondaryText)
                }

                Spacer(minLength: 8)

                headerStamp
            }

            if let notes = collection.notes, !notes.isEmpty {
                Text(notes)
                    .font(RoastTypography.body(12.5))
                    .foregroundStyle(RoastPalette.secondaryText)
                    .lineLimit(3)
                    .lineSpacing(2)
            }

            DottedRule(color: RoastPalette.darkInk.opacity(0.24))

            // Entry Strips
            if visibleEntries.isEmpty {
                Text("No entries in this collection yet.")
                    .font(RoastTypography.body(13))
                    .foregroundStyle(RoastPalette.secondaryText)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 9) {
                    ForEach(visibleEntries) { entry in
                        entryRow(entry)
                    }
                }
            }

            if overflowCount > 0 {
                Text("+\(overflowCount) MORE IN JOURNAL")
                    .font(RoastTypography.spaceMono(9.5, bold: true))
                    .tracking(1.0)
                    .foregroundStyle(RoastPalette.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 2)
            }

            DottedRule(color: RoastPalette.darkInk.opacity(0.24))

            // Footer
            HStack {
                Label("ROAST GOAT", systemImage: "cup.and.saucer.fill")
                    .font(RoastTypography.sectionHeading(9.5))
                    .tracking(1.5)
                    .foregroundStyle(RoastCardSwatch.linen.accentInk)
                Spacer()
                Text(formattedMonthYear)
                    .font(RoastTypography.spaceMono(9.5, bold: false))
                    .tracking(0.8)
                    .foregroundStyle(RoastPalette.secondaryText)
            }
        }
        .padding(22)
        .frame(width: 390)
        .letterpressCard(swatch: .linen, cornerRadius: 22)
    }

    @ViewBuilder
    private var headerStamp: some View {
        switch collection.stampKind {
        case .origin(let code):
            OriginStampView(countryCode: code, ink: RoastPalette.darkInk, size: 48)
        case .city(let name, let countryCode):
            CityStampView(city: name, countryCode: countryCode, ink: RoastPalette.darkInk)
        case .monogram(let raw):
            let letters = monogramLetters(from: raw)
            ZStack {
                Circle()
                    .strokeBorder(RoastPalette.darkInk.opacity(0.55), lineWidth: 1.3)
                    .frame(width: 46, height: 46)
                Circle()
                    .strokeBorder(
                        RoastPalette.darkInk.opacity(0.32),
                        style: StrokeStyle(lineWidth: 0.85, dash: [3, 2])
                    )
                    .frame(width: 39, height: 39)
                Text(letters)
                    .font(RoastTypography.spaceMono(12, bold: true))
                    .tracking(1.0)
                    .foregroundStyle(RoastPalette.darkInk)
            }
            .rotationEffect(.degrees(-5))
        }
    }

    private func entryRow(_ entry: SubDeckCollection.Entry) -> some View {
        let swatch = RoastCardSwatch.forSeed(entry.id)
        return HStack(alignment: .top, spacing: 10) {
            // Color swatch rail matching this card's color in the deck
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(swatch.background)
                .frame(width: 6)
                .overlay(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .strokeBorder(RoastPalette.darkInk.opacity(0.18), lineWidth: 0.5)
                )

            VStack(alignment: .leading, spacing: 2.5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(entry.title)
                        .font(RoastTypography.spaceMono(13, bold: true))
                        .foregroundStyle(RoastPalette.darkInk)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if let tier = entry.rating {
                        RatingBadgeView(tier: tier, compact: true, onSwatch: .linen)
                    } else if entry.kindTag == "UNCHARTED" {
                        Text("TO TRY")
                            .font(RoastTypography.spaceMono(8, bold: true))
                            .tracking(0.6)
                            .foregroundStyle(RoastPalette.darkInk)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(RoastPalette.unchartedTabFill, in: RoundedRectangle(cornerRadius: 4))
                    }
                }

                if !entry.subtitle.isEmpty {
                    Text(entry.subtitle)
                        .font(RoastTypography.workSans(11.5, weight: .medium))
                        .foregroundStyle(RoastPalette.secondaryText)
                        .lineLimit(1)
                }

                if !entry.detail.isEmpty {
                    Text(entry.detail)
                        .font(RoastTypography.workSans(11, weight: .regular, italic: true))
                        .foregroundStyle(RoastPalette.darkInk.opacity(0.66))
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(RoastPalette.inputSurface.opacity(0.75), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(RoastPalette.cardBorder, lineWidth: 0.7)
        )
    }

    private func monogramLetters(from text: String) -> String {
        let words = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: " ")
        if words.count >= 2 {
            let first = words[0].prefix(1)
            let second = words[1].prefix(1)
            return "\(first)\(second)".uppercased()
        }
        return String(text.prefix(2)).uppercased().isEmpty ? "RG" : String(text.prefix(2)).uppercased()
    }

    private var formattedMonthYear: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yyyy"
        return formatter.string(from: Date()).uppercased()
    }

    @MainActor
    static func renderImage(for collection: SubDeckCollection, scale: CGFloat = 3.0) -> UIImage? {
        let framed = ShareableSubDeckView(collection: collection)
            .padding(20)
            .background(RoastPalette.wholeWheat)
        let renderer = ImageRenderer(content: framed)
        renderer.scale = scale
        return renderer.uiImage
    }
}
