import Foundation

/// Stackable filter state for the Roasts + Recipes deck.
struct BeanFilter: Equatable {
    var originCountryCodes: Set<String> = []
    var roasterIDs: Set<UUID> = []
    var ratings: Set<RatingTier> = []
    var searchText: String = ""

    var isActive: Bool {
        !originCountryCodes.isEmpty
            || !roasterIDs.isEmpty
            || !ratings.isEmpty
            || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var activeCount: Int {
        originCountryCodes.count
            + roasterIDs.count
            + ratings.count
            + (searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0 : 1)
    }

    mutating func clearAll() {
        originCountryCodes.removeAll()
        roasterIDs.removeAll()
        ratings.removeAll()
        searchText = ""
    }

    func matches(_ bean: Bean) -> Bool {
        if !originCountryCodes.isEmpty {
            let code = bean.originCountryCode.uppercased()
            guard originCountryCodes.contains(code) else { return false }
        }

        if !roasterIDs.isEmpty {
            guard let id = bean.roaster?.id, roasterIDs.contains(id) else { return false }
        }

        if !ratings.isEmpty {
            guard let rating = bean.ratingTier, ratings.contains(rating) else { return false }
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !query.isEmpty {
            let haystack = [
                bean.name,
                bean.roaster?.name ?? "",
                bean.originCountryName,
                bean.originRegion,
                bean.process,
                bean.tastingNotes,
                bean.farmer,
            ]
            .joined(separator: " ")
            .localizedCaseInsensitiveContains(query)

            if !haystack { return false }
        }

        return true
    }

    func apply(to beans: [Bean]) -> [Bean] {
        beans.filter { matches($0) }
    }
}
