import SwiftUI

/// Bespoke circular coffee-export postmark stamp (e.g. `ETH · 09°N`) replacing default Apple flag emojis.
/// Adapts cleanly to any card's ink color with concentric dashed + solid rings and a slight ink-stamp tilt.
struct OriginStampView: View {
    let countryCode: String
    var ink: Color = RoastPalette.darkInk
    var size: CGFloat = 46

    private var exportCode: String {
        CountryFlag.exportCode(for: countryCode)
    }

    private var latitudeTag: String {
        CountryFlag.latitudeTag(for: countryCode)
    }

    var body: some View {
        if !exportCode.isEmpty {
            ZStack {
                // Outer dashed postmark ring
                Circle()
                    .strokeBorder(
                        ink.opacity(0.62),
                        style: StrokeStyle(lineWidth: 1.1, dash: [3, 2.5])
                    )

                // Inner crisp ring
                Circle()
                    .strokeBorder(ink.opacity(0.32), lineWidth: 0.7)
                    .padding(3.5)

                // Center export code + coffee-belt latitude
                VStack(spacing: -1) {
                    Text(exportCode)
                        .font(RoastTypography.spaceMono(size * 0.25, bold: true))
                        .tracking(0.8)
                        .foregroundStyle(ink)

                    Rectangle()
                        .fill(ink.opacity(0.38))
                        .frame(width: size * 0.42, height: 0.7)
                        .padding(.vertical, 1.5)

                    Text(latitudeTag)
                        .font(RoastTypography.spaceMono(size * 0.16, bold: false))
                        .tracking(0.4)
                        .foregroundStyle(ink.opacity(0.76))
                }
            }
            .frame(width: size, height: size)
            .rotationEffect(.degrees(-6))
            .accessibilityLabel("\(CountryFlag.countryName(for: countryCode)) origin stamp")
        }
    }
}

/// Compact inline origin tag pill (`ETH`) for filter chips and list rows.
struct OriginCodePill: View {
    let countryCode: String
    var ink: Color = RoastPalette.darkInk

    var body: some View {
        let code = CountryFlag.exportCode(for: countryCode)
        if !code.isEmpty {
            Text(code)
                .font(RoastTypography.spaceMono(10, bold: true))
                .tracking(0.7)
                .foregroundStyle(ink)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .overlay(
                    Capsule()
                        .strokeBorder(ink.opacity(0.45), lineWidth: 0.9)
                )
        }
    }
}

/// Bespoke rectangular travel/city stamp for Cafe cards (e.g. `NYC · US`, `AMS · NL`, `CPH · DK`).
struct CityStampView: View {
    let city: String
    var countryCode: String = ""
    var ink: Color = RoastPalette.darkInk

    private var cityCode: String {
        Self.code(for: city)
    }

    var body: some View {
        if !cityCode.isEmpty {
            VStack(spacing: 1) {
                Text(cityCode)
                    .font(RoastTypography.spaceMono(11.5, bold: true))
                    .tracking(1.1)
                    .foregroundStyle(ink)

                if !countryCode.isEmpty {
                    Rectangle()
                        .fill(ink.opacity(0.35))
                        .frame(width: 22, height: 0.7)
                    Text(CountryFlag.exportCode(for: countryCode))
                        .font(RoastTypography.spaceMono(7.5))
                        .tracking(0.8)
                        .foregroundStyle(ink.opacity(0.78))
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(
                        ink.opacity(0.58),
                        style: StrokeStyle(lineWidth: 1.0, dash: [3, 2])
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(ink.opacity(0.28), lineWidth: 0.6)
                    .padding(2.5)
            )
            .rotationEffect(.degrees(-4.5))
            .accessibilityLabel("\(city) city stamp")
        }
    }

    /// Generates an iconic 3-letter city stamp code (e.g. "New York" -> "NYC", "San Francisco" -> "SFO").
    static func code(for city: String) -> String {
        let trimmed = city.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        let known: [String: String] = [
            "new york": "NYC",
            "new york city": "NYC",
            "brooklyn": "BKN",
            "los angeles": "LAX",
            "san francisco": "SFO",
            "chicago": "CHI",
            "seattle": "SEA",
            "portland": "PDX",
            "austin": "ATX",
            "boston": "BOS",
            "philadelphia": "PHL",
            "washington": "DCA",
            "washington, dc": "DCA",
            "miami": "MIA",
            "denver": "DEN",
            "london": "LON",
            "paris": "PAR",
            "amsterdam": "AMS",
            "copenhagen": "CPH",
            "tokyo": "TYO",
            "kyoto": "UKY",
            "seoul": "SEL",
            "melbourne": "MEL",
            "sydney": "SYD",
            "berlin": "BER",
            "lisbon": "LIS",
            "madrid": "MAD",
            "barcelona": "BCN",
            "rome": "ROM",
            "milan": "MIL",
            "mexico city": "CDMX",
            "toronto": "YYZ",
            "vancouver": "YVR",
            "montreal": "YUL",
            "aarhus": "AAR",
            "rogers": "ROG",
        ]

        let lowered = trimmed.lowercased()
        if let mapped = known[lowered] {
            return mapped
        }

        let words = trimmed.split(whereSeparator: { !$0.isLetter })
        if words.count >= 2 {
            let initials = words.prefix(3).compactMap { $0.first }.map { String($0).uppercased() }.joined()
            if initials.count >= 2 { return initials }
        }
        return String(trimmed.filter(\.isLetter).prefix(3)).uppercased()
    }
}
