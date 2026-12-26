import Foundation

/// Converts ISO 3166-1 alpha-2 country codes (e.g. "ET", "CO", "US") into Unicode flag emojis
/// and localized country names for alphabetical filter dropdowns.
enum CountryFlag {
    private static let regionalIndicatorBase: UInt32 = 127397

    static func emoji(for countryCode: String) -> String {
        let code = countryCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard code.count == 2, code.unicodeScalars.allSatisfy({ $0.value >= 65 && $0.value <= 90 }) else {
            return ""
        }
        var scalars = String.UnicodeScalarView()
        for scalar in code.unicodeScalars {
            if let indicator = UnicodeScalar(regionalIndicatorBase + scalar.value) {
                scalars.append(indicator)
            }
        }
        return String(scalars)
    }

    static func countryName(for countryCode: String, locale: Locale = .current) -> String {
        let code = countryCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard code.count == 2 else { return "" }
        return locale.localizedString(forRegionCode: code) ?? code
    }

    /// Returns all ISO country codes sorted alphabetically by localized name.
    static func allCountriesSorted(locale: Locale = .current) -> [(code: String, name: String, flag: String)] {
        Locale.Region.isoRegions
            .filter { $0.subRegions.isEmpty && $0.identifier.count == 2 }
            .compactMap { region in
                let code = region.identifier.uppercased()
                let flag = emoji(for: code)
                guard !flag.isEmpty else { return nil }
                let name = countryName(for: code, locale: locale)
                return (code: code, name: name, flag: flag)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
