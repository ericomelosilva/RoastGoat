import CoreLocation
import Foundation
import MapKit
import UIKit

/// Native Apple MapKit place lookup, Google Maps / Apple Maps link importer,
/// and one-tap walking directions helper (zero external API keys).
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

    struct ParsedMapLink: Equatable {
        var name: String?
        var address: String?
        var latitude: Double?
        var longitude: Double?
        var queryFallback: String?

        var hasCoordinates: Bool {
            latitude != nil && longitude != nil
        }
    }

    static var isGoogleMapsInstalled: Bool {
        guard let url = URL(string: "comgooglemaps://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }

    // MARK: - Maps Link Detection & Extraction

    /// Extracts the first Apple Maps or Google Maps URL from raw text (e.g. clipboard share text
    /// like `"SEY Coffee\nhttps://maps.app.goo.gl/..."` or a bare URL).
    static func extractMapsURL(from rawText: String) -> URL? {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // Check direct URL first
        if let direct = URL(string: trimmed), isSupportedMapsURL(direct) {
            return direct
        }

        // Otherwise scan tokens / NSDataDetector for an embedded Maps link
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            let range = NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
            for match in detector.matches(in: trimmed, options: [], range: range) {
                if let url = match.url, isSupportedMapsURL(url) {
                    return url
                }
            }
        }
        return nil
    }

    static func isMapsLink(_ rawText: String) -> Bool {
        extractMapsURL(from: rawText) != nil
    }

    static func isSupportedMapsURL(_ url: URL) -> Bool {
        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "comgooglemaps" || scheme == "maps" {
            return true
        }
        guard scheme == "http" || scheme == "https",
              let host = url.host?.lowercased() else {
            return false
        }
        if host == "maps.apple.com" || host == "maps.apple" || host.hasSuffix(".maps.apple.com") {
            return true
        }
        if host == "maps.app.goo.gl" || host == "maps.google.com" || host.hasPrefix("maps.google.") {
            return true
        }
        if (host == "google.com" || host.hasPrefix("www.google.") || host.hasSuffix(".google.com"))
            && url.path.lowercased().contains("/maps") {
            return true
        }
        if host == "goo.gl" && url.path.lowercased().hasPrefix("/maps") {
            return true
        }
        return false
    }

    /// Pure parser for expanded Apple Maps and Google Maps URLs (tested directly in unit tests).
    static func parseMapsURL(_ url: URL) -> ParsedMapLink {
        var result = ParsedMapLink()
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let queryItems = components?.queryItems ?? []
        func queryValue(_ keys: [String]) -> String? {
            for key in keys {
                if let v = queryItems.first(where: { $0.name.lowercased() == key })?.value,
                   !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    return decodePlusEncoded(v)
                }
            }
            return nil
        }

        let absString = url.absoluteString

        // 1. Place Name from Google `/maps/place/<Name>/...`
        if let placeName = extractGooglePlaceName(from: url.path) {
            result.name = placeName
        }

        // 2. Place Name or Query from `q`, `query`, `name`, `daddr`
        if let q = queryValue(["name", "q", "query", "daddr"]) {
            if let pair = parseLatLonPair(q) {
                result.latitude = pair.lat
                result.longitude = pair.lon
            } else {
                if result.name == nil {
                    result.name = q
                } else {
                    result.queryFallback = q
                }
            }
        }

        // 3. Explicit address (common in Apple Maps share links: `?address=...&ll=...&q=...`)
        if let addr = queryValue(["address"]) {
            result.address = addr
        }

        // 4. Exact Google Place Pin coordinates `!3d<lat>!4d<lon>` (highest precision!)
        if let exactPin = extractGoogleDataPin(from: absString) {
            result.latitude = exactPin.lat
            result.longitude = exactPin.lon
        }

        // 5. Explicit coordinate query params (`ll`, `sll`, `coordinate`, `center`, `destination`)
        if !result.hasCoordinates,
           let coordParam = queryValue(["ll", "sll", "coordinate", "center", "destination"]),
           let pair = parseLatLonPair(coordParam) {
            result.latitude = pair.lat
            result.longitude = pair.lon
        }

        // 6. Google viewport coordinates `/@<lat>,<lon>,17z`
        if !result.hasCoordinates, let viewport = extractGoogleAtCoordinates(from: absString) {
            result.latitude = viewport.lat
            result.longitude = viewport.lon
        }

        // 7. If `name` looks like a street address rather than a shop name, treat cleanly
        if result.queryFallback == nil {
            result.queryFallback = [result.name, result.address]
                .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: ", ")
        }

        return result
    }

    /// Imports a cafe directly from an Apple Maps or Google Maps share link (including short
    /// `maps.app.goo.gl/...` and `maps.apple/p/...` links), enriching with City, Neighborhood,
    /// Country Code, Website, and exact Coordinates.
    static func importFromMapsLink(_ rawText: String) async -> PlaceMatch? {
        guard let initialURL = extractMapsURL(from: rawText) else { return nil }

        // Some apps copy `"Cafe Name\nhttps://maps.app.goo.gl/..."` — capture any leading text as a name hint!
        let leadingNameHint = extractLeadingNameHint(from: rawText, url: initialURL)

        // Expand shortened redirect links (`maps.app.goo.gl`, `goo.gl/maps`, `maps.apple/p/...`)
        let expandedURL = await resolveRedirectedURL(initialURL)
        var parsed = parseMapsURL(expandedURL)
        if parsed.name == nil, let hint = leadingNameHint {
            parsed.name = hint
        }

        // Case A: We have exact coordinates from the Maps link
        if let lat = parsed.latitude, let lon = parsed.longitude {
            let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)

            // 1. Try a tight regional Apple MapKit POI lookup around the exact pin
            //    to grab website + canonical neighborhood/city if Apple Maps knows this shop.
            if let searchName = parsed.name, !searchName.isEmpty {
                let region = MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005)
                )
                let regionalMatches = await searchPlaces(query: searchName, region: region)
                if let closest = closestMatch(to: coordinate, in: regionalMatches, maxMeters: 250) {
                    // Preserve the Google/Apple Maps link name if it's more specific
                    return PlaceMatch(
                        name: closest.name.isEmpty ? searchName : closest.name,
                        city: closest.city,
                        neighborhood: closest.neighborhood,
                        countryCode: closest.countryCode,
                        subtitle: closest.subtitle,
                        latitude: lat,
                        longitude: lon,
                        websiteURL: closest.websiteURL
                    )
                }
            }

            // 2. Always fall back cleanly to CoreLocation reverse geocoding at the exact pin
            //    (works globally even for tiny indie cafes missing from Apple POI database!)
            let placemark = await reverseGeocode(coordinate: coordinate)
            let city = placemark?.locality ?? placemark?.subAdministrativeArea ?? ""
            let neighborhood = placemark?.subLocality ?? ""
            let countryCode = placemark?.isoCountryCode?.uppercased() ?? ""
            let street = [placemark?.subThoroughfare, placemark?.thoroughfare]
                .compactMap { $0 }
                .joined(separator: " ")

            let resolvedName = parsed.name
                ?? placemark?.areasOfInterest?.first
                ?? (!street.isEmpty ? street : nil)
                ?? (!city.isEmpty ? city : "Pinned Cafe")

            let subtitleParts = [
                street.isEmpty ? parsed.address : street,
                neighborhood.isEmpty ? nil : neighborhood,
                city.isEmpty ? nil : city,
                countryCode.isEmpty ? nil : countryCode,
            ].compactMap { $0 }

            return PlaceMatch(
                name: resolvedName,
                city: city,
                neighborhood: neighborhood,
                countryCode: countryCode,
                subtitle: subtitleParts.joined(separator: " · "),
                latitude: lat,
                longitude: lon,
                websiteURL: ""
            )
        }

        // Case B: Link only contained a place name / address query (no coordinates)
        if let query = parsed.queryFallback ?? parsed.name ?? parsed.address, !query.isEmpty {
            let matches = await searchPlaces(query: query)
            return matches.first
        }

        return nil
    }

    // MARK: - Apple MapKit Search

    /// Searches Apple MapKit for cafes/coffee shops matching the user's query (free, zero API keys).
    static func searchPlaces(query: String, region: MKCoordinateRegion? = nil) async -> [PlaceMatch] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        request.resultTypes = [.pointOfInterest, .address]
        if let region {
            request.region = region
        }

        do {
            let response = try await MKLocalSearch(request: request).start()
            return response.mapItems.prefix(8).map { item in
                let placemark = item.placemark
                let coord = placemark.coordinate
                let city = placemark.locality ?? placemark.subAdministrativeArea ?? ""
                let neighborhood = placemark.subLocality ?? ""
                let countryCode = placemark.isoCountryCode?.uppercased() ?? ""
                let street = [placemark.subThoroughfare, placemark.thoroughfare]
                    .compactMap { $0 }
                    .joined(separator: " ")

                let subtitleParts = [
                    street.isEmpty ? nil : street,
                    neighborhood.isEmpty ? nil : neighborhood,
                    city.isEmpty ? nil : city,
                    countryCode.isEmpty ? nil : countryCode,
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

    // MARK: - Turn-by-Turn Routing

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

    // MARK: - Private Link Resolution & Parsing Helpers

    private static func resolveRedirectedURL(_ url: URL) async -> URL {
        let host = url.host?.lowercased() ?? ""
        let needsExpansion = host == "maps.app.goo.gl"
            || host == "goo.gl"
            || (host == "maps.apple" && url.path.lowercased().hasPrefix("/p/"))

        guard needsExpansion else { return url }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 8
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let finalURL = response.url, finalURL.absoluteString != url.absoluteString {
                // If Google redirected to a consent page carrying `?continue=<real-maps-url>`, unwrap it!
                if let components = URLComponents(url: finalURL, resolvingAgainstBaseURL: false),
                   let continueParam = components.queryItems?.first(where: { $0.name == "continue" })?.value,
                   let unwrapped = URL(string: continueParam),
                   isSupportedMapsURL(unwrapped) {
                    return unwrapped
                }
                return finalURL
            }

            // Fallback: scan short HTML redirect meta/canonical link if server used client-side redirect
            if let html = String(data: data, encoding: .utf8),
               let embedded = extractEmbeddedMapsURL(fromHTML: html) {
                return embedded
            }
        } catch {
            // Fall through to original URL
        }
        return url
    }

    private static func extractEmbeddedMapsURL(fromHTML html: String) -> URL? {
        let pattern = #"https://(?:www\.google\.com/maps/[^\s"'<>]+|maps\.apple\.com/[^\s"'<>]+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(html.startIndex..<html.endIndex, in: html)
        if let match = regex.firstMatch(in: html, range: range),
           let swiftRange = Range(match.range, in: html) {
            let raw = String(html[swiftRange]).replacingOccurrences(of: "&amp;", with: "&")
            return URL(string: raw)
        }
        return nil
    }

    private static func extractGooglePlaceName(from path: String) -> String? {
        // Matches `/maps/place/<Name>/...`
        let pattern = #"/maps/place/([^/]+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(path.startIndex..<path.endIndex, in: path)
        guard let match = regex.firstMatch(in: path, range: range),
              match.numberOfRanges > 1,
              let nameRange = Range(match.range(at: 1), in: path) else {
            return nil
        }
        let decoded = decodePlusEncoded(String(path[nameRange]))
        // Ignore raw coordinate strings accidentally placed in `/place/40.7,-73.9`
        if parseLatLonPair(decoded) != nil { return nil }
        return decoded.isEmpty ? nil : decoded
    }

    private static func extractGoogleDataPin(from urlString: String) -> (lat: Double, lon: Double)? {
        // Exact place pin inside Google Maps data blob: `!3d40.705324!4d-73.932425`
        let pattern = #"!3d(-?\d+(?:\.\d+)?)!4d(-?\d+(?:\.\d+)?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(urlString.startIndex..<urlString.endIndex, in: urlString)
        // Prefer the last match (Google sometimes includes a viewport pin before the selected POI pin)
        guard let match = regex.matches(in: urlString, range: range).last,
              match.numberOfRanges == 3,
              let latRange = Range(match.range(at: 1), in: urlString),
              let lonRange = Range(match.range(at: 2), in: urlString),
              let lat = Double(urlString[latRange]),
              let lon = Double(urlString[lonRange]),
              isValidCoordinate(lat: lat, lon: lon) else {
            return nil
        }
        return (lat, lon)
    }

    private static func extractGoogleAtCoordinates(from urlString: String) -> (lat: Double, lon: Double)? {
        let pattern = #"@(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(urlString.startIndex..<urlString.endIndex, in: urlString)
        guard let match = regex.firstMatch(in: urlString, range: range),
              match.numberOfRanges == 3,
              let latRange = Range(match.range(at: 1), in: urlString),
              let lonRange = Range(match.range(at: 2), in: urlString),
              let lat = Double(urlString[latRange]),
              let lon = Double(urlString[lonRange]),
              isValidCoordinate(lat: lat, lon: lon) else {
            return nil
        }
        return (lat, lon)
    }

    private static func parseLatLonPair(_ text: String) -> (lat: Double, lon: Double)? {
        let parts = text
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard parts.count == 2,
              let lat = Double(parts[0]),
              let lon = Double(parts[1]),
              isValidCoordinate(lat: lat, lon: lon) else {
            return nil
        }
        return (lat, lon)
    }

    private static func isValidCoordinate(lat: Double, lon: Double) -> Bool {
        (-90.0...90.0).contains(lat) && (-180.0...180.0).contains(lon)
    }

    private static func decodePlusEncoded(_ text: String) -> String {
        let withSpaces = text.replacingOccurrences(of: "+", with: " ")
        return (withSpaces.removingPercentEncoding ?? withSpaces)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func extractLeadingNameHint(from rawText: String, url: URL) -> String? {
        let stripped = rawText
            .replacingOccurrences(of: url.absoluteString, with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !stripped.isEmpty else { return nil }
        let firstLine = stripped
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty })
        guard let firstLine, firstLine.count <= 80, !firstLine.lowercased().hasPrefix("http") else {
            return nil
        }
        return firstLine
    }

    private static func closestMatch(
        to coordinate: CLLocationCoordinate2D,
        in matches: [PlaceMatch],
        maxMeters: CLLocationDistance
    ) -> PlaceMatch? {
        let target = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        var best: (match: PlaceMatch, distance: CLLocationDistance)?
        for match in matches {
            let loc = CLLocation(latitude: match.latitude, longitude: match.longitude)
            let dist = target.distance(from: loc)
            if dist <= maxMeters, best == nil || dist < best!.distance {
                best = (match, dist)
            }
        }
        return best?.match
    }

    private static func reverseGeocode(coordinate: CLLocationCoordinate2D) async -> CLPlacemark? {
        let geocoder = CLGeocoder()
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return try? await geocoder.reverseGeocodeLocation(location).first
    }
}
