import CoreLocation
import Foundation
import MapKit
import SwiftData

/// Resolves map coordinates for Cafes and Roasters directly from their logged metadata
/// (name, city, neighborhood, country, roaster location, or linked cafes) using native Apple MapKit.
enum LocationResolver {
    /// Builds the prioritized metadata search queries for a Cafe.
    static func metadataQueries(for cafe: Cafe) -> [String] {
        var queries: [String] = []
        let name = cafe.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let neighborhood = cafe.neighborhood.trimmingCharacters(in: .whitespacesAndNewlines)
        let city = cafe.city.trimmingCharacters(in: .whitespacesAndNewlines)
        let country = CountryFlag.countryName(for: cafe.countryCode)

        let full = [name, neighborhood, city, country].filter { !$0.isEmpty }.joined(separator: ", ")
        if !full.isEmpty { queries.append(full) }

        let nameCity = [name, city].filter { !$0.isEmpty }.joined(separator: ", ")
        if !nameCity.isEmpty && nameCity != full { queries.append(nameCity) }

        let areaOnly = [neighborhood, city, country].filter { !$0.isEmpty }.joined(separator: ", ")
        if !areaOnly.isEmpty && !queries.contains(areaOnly) { queries.append(areaOnly) }

        return queries
    }

    /// Builds the prioritized metadata search queries for a Roaster.
    static func metadataQueries(for roaster: Roaster) -> [String] {
        var queries: [String] = []
        let name = roaster.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let location = roaster.location.trimmingCharacters(in: .whitespacesAndNewlines)

        if !name.isEmpty && !location.isEmpty {
            queries.append("\(name), \(location)")
        }
        if !location.isEmpty {
            queries.append(location)
        }
        if !name.isEmpty && location.isEmpty {
            queries.append("\(name) coffee roaster")
        }
        return queries
    }

    /// Resolves and caches missing coordinates for all Cafes and Roasters from their metadata.
    @MainActor
    static func resolveMissingCoordinates(
        cafes: [Cafe],
        roasters: [Roaster],
        context: ModelContext
    ) async -> Int {
        var updatedCount = 0

        for cafe in cafes where !cafe.hasCoordinates {
            for query in metadataQueries(for: cafe) {
                if let match = await firstCoordinateMatch(for: query) {
                    cafe.latitude = match.latitude
                    cafe.longitude = match.longitude
                    if cafe.countryCode.isEmpty, !match.countryCode.isEmpty {
                        cafe.countryCode = match.countryCode
                    }
                    updatedCount += 1
                    break
                }
            }
        }

        for roaster in roasters where !roaster.hasCoordinates {
            // First check if a linked cafe already has coordinates when roaster has no explicit location string
            if roaster.location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let linkedCafe = roaster.sortedCafes.first(where: { $0.hasCoordinates }) {
                roaster.latitude = linkedCafe.latitude
                roaster.longitude = linkedCafe.longitude
                updatedCount += 1
                continue
            }

            for query in metadataQueries(for: roaster) {
                if let match = await firstCoordinateMatch(for: query) {
                    roaster.latitude = match.latitude
                    roaster.longitude = match.longitude
                    updatedCount += 1
                    break
                }
            }
        }

        if updatedCount > 0 {
            try? context.save()
        }
        return updatedCount
    }

    private static func firstCoordinateMatch(for query: String) async -> (latitude: Double, longitude: Double, countryCode: String)? {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        do {
            let response = try await MKLocalSearch(request: request).start()
            guard let item = response.mapItems.first else { return nil }
            let coord = item.placemark.coordinate
            let country = item.placemark.isoCountryCode?.uppercased() ?? ""
            return (coord.latitude, coord.longitude, country)
        } catch {
            return nil
        }
    }
}
