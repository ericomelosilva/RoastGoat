import Foundation

/// Represents a coffee origin country with ISO-2 & ISO-3 coffee-export codes, latitude stamp,
/// localized name, and optional signature coffee regions.
struct OriginCountry: Identifiable, Hashable {
    let code: String
    let iso3Code: String
    let latitudeTag: String
    let name: String
    let flag: String
    let famousRegions: String?

    var id: String { code }
}

/// Provides curated specialty-coffee origins, coffee-export postmark codes (`ETH`, `COL`, `BRA`),
/// latitude tags (`09°N`), and localized country names.
enum CountryFlag {
    private static let regionalIndicatorBase: UInt32 = 127397

    private struct CoffeeEntry {
        let code: String
        let iso3: String
        let latitude: String
        let regions: String
    }

    /// Curated Coffee Belt origins ordered with the most iconic specialty coffee producers at the top.
    private static let topCoffeeEntries: [CoffeeEntry] = [
        CoffeeEntry(code: "ET", iso3: "ETH", latitude: "09°N", regions: "Yirgacheffe · Sidama · Guji · Gedeb"),
        CoffeeEntry(code: "CO", iso3: "COL", latitude: "04°N", regions: "Huila · Cauca · Tolima · Antioquia"),
        CoffeeEntry(code: "BR", iso3: "BRA", latitude: "14°S", regions: "Sul de Minas · Mogiana · Cerrado"),
        CoffeeEntry(code: "KE", iso3: "KEN", latitude: "01°S", regions: "Nyeri · Kirinyaga · Murang'a"),
        CoffeeEntry(code: "GT", iso3: "GTM", latitude: "15°N", regions: "Huehuetenango · Antigua · Atitlán"),
        CoffeeEntry(code: "CR", iso3: "CRI", latitude: "10°N", regions: "Tarrazú · West Valley · Central Valley"),
        CoffeeEntry(code: "PA", iso3: "PAN", latitude: "09°N", regions: "Boquete · Volcán"),
        CoffeeEntry(code: "SV", iso3: "SLV", latitude: "14°N", regions: "Santa Ana · Ahuachapán"),
        CoffeeEntry(code: "HN", iso3: "HND", latitude: "15°N", regions: "Copán · Marcala · Santa Bárbara"),
        CoffeeEntry(code: "PE", iso3: "PER", latitude: "09°S", regions: "Cajamarca · Cusco · Amazonas"),
        CoffeeEntry(code: "MX", iso3: "MEX", latitude: "17°N", regions: "Chiapas · Oaxaca · Veracruz"),
        CoffeeEntry(code: "NI", iso3: "NIC", latitude: "13°N", regions: "Jinotega · Matagalpa · Nueva Segovia"),
        CoffeeEntry(code: "RW", iso3: "RWA", latitude: "02°S", regions: "Nyamasheke · Huye · Gakenke"),
        CoffeeEntry(code: "BI", iso3: "BDI", latitude: "03°S", regions: "Kayanza · Ngozi · Muyinga"),
        CoffeeEntry(code: "ID", iso3: "IDN", latitude: "02°S", regions: "Sumatra · Java · Sulawesi · Flores"),
        CoffeeEntry(code: "YE", iso3: "YEM", latitude: "15°N", regions: "Haraz · Sana'a · Bani Matar"),
        CoffeeEntry(code: "UG", iso3: "UGA", latitude: "01°N", regions: "Mount Elgon · Rwenzori"),
        CoffeeEntry(code: "TZ", iso3: "TZA", latitude: "06°S", regions: "Kilimanjaro · Mbeya"),
        CoffeeEntry(code: "PG", iso3: "PNG", latitude: "06°S", regions: "Western & Eastern Highlands"),
        CoffeeEntry(code: "IN", iso3: "IND", latitude: "13°N", regions: "Chikmagalur · Coorg · Malabar"),
        CoffeeEntry(code: "VN", iso3: "VNM", latitude: "12°N", regions: "Da Lat · Central Highlands"),
        CoffeeEntry(code: "BO", iso3: "BOL", latitude: "16°S", regions: "Caranavi · Yungas"),
        CoffeeEntry(code: "EC", iso3: "ECU", latitude: "02°S", regions: "Loja · Pichincha · Imbabura"),
        CoffeeEntry(code: "CD", iso3: "COD", latitude: "02°S", regions: "North & South Kivu"),
        CoffeeEntry(code: "JM", iso3: "JAM", latitude: "18°N", regions: "Blue Mountains"),
        CoffeeEntry(code: "US", iso3: "USA", latitude: "19°N", regions: "Kona (Hawaii) · California"),
        CoffeeEntry(code: "CN", iso3: "CHN", latitude: "23°N", regions: "Yunnan"),
        CoffeeEntry(code: "TH", iso3: "THA", latitude: "19°N", regions: "Chiang Mai · Chiang Rai"),
        CoffeeEntry(code: "MM", iso3: "MMR", latitude: "21°N", regions: "Shan State"),
    ]

    private static let entryLookup: [String: CoffeeEntry] = Dictionary(
        uniqueKeysWithValues: topCoffeeEntries.map { ($0.code, $0) }
    )

    static let topCoffeeCountryCodes: Set<String> = Set(topCoffeeEntries.map(\.code))

    /// 3-letter coffee export code (e.g. `"ET"` → `"ETH"`), falling back to uppercase code.
    static func exportCode(for countryCode: String) -> String {
        let code = countryCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !code.isEmpty else { return "" }
        return entryLookup[code]?.iso3 ?? code
    }

    /// Approximate coffee-belt latitude tag (e.g. `"ET"` → `"09°N"`), or `"ORIG"` for unlisted regions.
    static func latitudeTag(for countryCode: String) -> String {
        let code = countryCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return entryLookup[code]?.latitude ?? "ORIG"
    }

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

    static func topCoffeeCountries(locale: Locale = .current) -> [OriginCountry] {
        topCoffeeEntries.map { entry in
            OriginCountry(
                code: entry.code,
                iso3Code: entry.iso3,
                latitudeTag: entry.latitude,
                name: countryName(for: entry.code, locale: locale),
                flag: emoji(for: entry.code),
                famousRegions: entry.regions
            )
        }
    }

    static func otherCountriesSorted(locale: Locale = .current) -> [OriginCountry] {
        allCountriesSorted(locale: locale)
            .filter { !topCoffeeCountryCodes.contains($0.code) }
            .map {
                OriginCountry(
                    code: $0.code,
                    iso3Code: $0.code,
                    latitudeTag: "ORIG",
                    name: $0.name,
                    flag: $0.flag,
                    famousRegions: nil
                )
            }
    }

    static func searchOrigins(
        query: String,
        locale: Locale = .current
    ) -> (coffeeOrigins: [OriginCountry], otherCountries: [OriginCountry]) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let coffee = topCoffeeCountries(locale: locale)
        guard !trimmed.isEmpty else {
            return (coffeeOrigins: coffee, otherCountries: [])
        }

        let matchingCoffee = coffee.filter { country in
            country.name.localizedCaseInsensitiveContains(trimmed)
                || country.code.localizedCaseInsensitiveContains(trimmed)
                || country.iso3Code.localizedCaseInsensitiveContains(trimmed)
                || (country.famousRegions?.localizedCaseInsensitiveContains(trimmed) ?? false)
        }

        let matchingOther = otherCountriesSorted(locale: locale).filter { country in
            country.name.localizedCaseInsensitiveContains(trimmed)
                || country.code.localizedCaseInsensitiveContains(trimmed)
        }

        return (coffeeOrigins: matchingCoffee, otherCountries: matchingOther)
    }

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
