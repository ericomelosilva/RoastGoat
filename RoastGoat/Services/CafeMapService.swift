import CoreLocation
import Foundation
import MapKit
import UIKit

/// Native Apple MapKit place lookup & one-tap routing helper (Apple Maps + Google Maps deep link).
enum CafeMapService {
    struct PlaceMatch: Identifiable {
        let id = UUID()
        let name: String
        let city: String
        let neighborhood: String
        let countryCode: String
        let subtitle: String
        let latitude: Double
        let longitude: Double
        let websiteURL: String
    }

    static var isGoogleMapsInstalled: Bool {
        guard let url = URL(string: "comgooglemaps://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    /// Searches Apple MapKit for cafes/coffee shops matching the user's query (free, zero API keys).
    static func searchPlaces(query: String) async -> [PlaceMatch] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.resultTypes = [.pointOfInterest, .address]

        do {
            let response = try await MKLocalSearch(request: request).start()
            return response.mapItems.prefix(8).map { item in
                let placemark = item.placemark
                let coord = placemark.coordinate
                let city = placemark.locality ?? placemark.subAdministrativeArea ?? ""
                let neighborhood = placemark.subLocality ?? ""
                let countryCode = placemark.isoCountryCode?.uppercased() ?? ""
                let subtitleParts = [
                    placemark.thoroughfare,
                    neighborhood.isEmpty ? nil : neighborhood,
                    city.isEmpty ? nil : city,
                ].compactMap { $0 }

                return PlaceMatch(
                    name: item.name ?? trimmed,
                    city: city,
                    neighborhood: neighborhood,
                    countryCode: countryCode,
                    subtitle: subtitleParts.joined(separator: " · "),
                    latitude: coord.latitude,
                    longitude: coord.longitude,
                    websiteURL: item.url?.absoluteString ?? ""
                )
            }
        } catch {
            return []
        }
    }

    /// Opens turn-by-turn routing in Apple Maps.
    static func routeInAppleMaps(name: String, latitude: Double, longitude: Double) {
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let mapItem = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        mapItem.name = name
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking,
        ])
    }

    /// Opens turn-by-turn routing in Google Maps app (or web fallback).
    static func routeInGoogleMaps(name: String, latitude: Double, longitude: Double) {
        let encodedName = name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if isGoogleMapsInstalled,
           let appURL = URL(string: "comgooglemaps://?daddr=\(latitude),\(longitude)&q=\(encodedName)&directionsmode=walking") {
            UIApplication.shared.open(appURL)
        } else if let webURL = URL(string: "https://www.google.com/maps/dir/?api=1&destination=\(latitude),\(longitude)") {
            UIApplication.shared.open(webURL)
        }
    }
}
