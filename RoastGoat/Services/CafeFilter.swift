import Foundation

/// Stackable filter state for the Cafes deck (City, Vibe, Roaster, Rating).
struct CafeFilter: Equatable {
    var cities: Set<String> = []
    var vibes: Set<String> = []
    var roasterIDs: Set<UUID> = []
    var ratings: Set<RatingTier> = []

    var isActive: Bool {
        !cities.isEmpty || !vibes.isEmpty || !roasterIDs.isEmpty || !ratings.isEmpty
    }

    var activeCount: Int {
        cities.count + vibes.count + roasterIDs.count + ratings.count
    }

    mutating func clearAll() {
        cities.removeAll()
        vibes.removeAll()
        roasterIDs.removeAll()
        ratings.removeAll()
    }

    func matches(_ cafe: Cafe) -> Bool {
        if !cities.isEmpty {
            let cityKey = cafe.city.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let normalizedSet = Set(cities.map { $0.lowercased() })
            guard normalizedSet.contains(cityKey) else { return false }
        }

        if !vibes.isEmpty {
            let cafeVibes = Set(cafe.vibes.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
            let requiredVibes = Set(vibes.map { $0.lowercased() })
            // Stackable: cafe must have all selected vibes
            guard requiredVibes.isSubset(of: cafeVibes) else { return false }
        }

        if !roasterIDs.isEmpty {
            guard let id = cafe.roaster?.id, roasterIDs.contains(id) else { return false }
        }

        if !ratings.isEmpty {
            guard let rating = cafe.ratingTier, ratings.contains(rating) else { return false }
        }

        return true
    }

    func apply(to cafes: [Cafe]) -> [Cafe] {
        cafes.filter { matches($0) }
    }
}
