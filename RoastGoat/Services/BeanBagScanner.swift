import Foundation
import UIKit
import Vision

/// On-device coffee bag label scanner powered by Apple's `Vision` framework (`VNRecognizeTextRequest`).
/// Runs 100% locally on-device (offline, private, zero cloud APIs) to extract coffee metadata
/// from bag photos automatically.
enum BeanBagScanner {
    struct ExtractedMetadata: Equatable {
        var name: String?
        var roasterName: String?
        var originCountryCode: String?
        var originRegion: String?
        var process: String?
        var altitude: String?
        var farmer: String?
        var roastLevel: String?
        var variety: String?
        var tastingNotes: String?
        var brewMethod: String?

        var populatedFieldCount: Int {
            [
                name, roasterName, originCountryCode, originRegion,
                process, altitude, farmer, roastLevel, variety, tastingNotes, brewMethod,
            ]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .count
        }
    }

    // MARK: - On-Device Vision OCR

    static func scan(imageData: Data, knownRoasterNames: [String] = []) async -> ExtractedMetadata {
        guard let uiImage = UIImage(data: imageData), let cgImage = uiImage.cgImage else {
            return ExtractedMetadata()
        }

        let lines: [String] = await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest { request, _ in
                    let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
                    // Sort top-to-bottom (Vision origin is bottom-left, so higher maxY = higher on bag)
                    let sorted = observations.sorted { lhs, rhs in
                        if abs(lhs.boundingBox.midY - rhs.boundingBox.midY) > 0.025 {
                            return lhs.boundingBox.midY > rhs.boundingBox.midY
                        }
                        return lhs.boundingBox.minX < rhs.boundingBox.minX
                    }
                    let texts = sorted.compactMap { $0.topCandidates(1).first?.string }
                    continuation.resume(returning: texts)
                }
                request.recognitionLevel = .accurate
                request.usesLanguageCorrection = true

                let handler = VNImageRequestHandler(
                    cgImage: cgImage,
                    orientation: cgImageOrientation(from: uiImage.imageOrientation),
                    options: [:]
                )
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: [])
                }
            }
        }

        return parse(lines: lines, knownRoasterNames: knownRoasterNames)
    }

    // MARK: - Deterministic Coffee Label Parser (Testable)

    static func parse(lines: [String], knownRoasterNames: [String] = []) -> ExtractedMetadata {
        let cleaned = lines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !cleaned.isEmpty else { return ExtractedMetadata() }

        var result = ExtractedMetadata()
        var consumedIndices = Set<Int>()
        let fullText = cleaned.joined(separator: "\n")

        // 1. Known Roaster match or roaster label line
        for (idx, line) in cleaned.enumerated() {
            if let match = knownRoasterNames.first(where: {
                !$0.isEmpty && line.localizedCaseInsensitiveContains($0)
            }) {
                result.roasterName = match
                consumedIndices.insert(idx)
                break
            }
            if let labeled = extractLabeledValue(from: line, nextLine: nextIfValue(cleaned, after: idx), prefixes: ["roasted by", "roaster"]) {
                result.roasterName = labeled.value
                consumedIndices.insert(idx)
                if labeled.usedNextLine { consumedIndices.insert(idx + 1) }
                break
            }
            let lower = line.lowercased()
            if result.roasterName == nil && (lower.contains("coffee roaster") || lower.contains("roasters") || lower.contains("coffee lab") || lower.contains("roastery")) {
                result.roasterName = cleanTitleCaseIfShouting(line)
                consumedIndices.insert(idx)
            }
        }

        // 2. Explicit labeled fields (Origin, Region, Process, Altitude, Producer/Farmer, Variety, Notes, Roast)
        for (idx, line) in cleaned.enumerated() {
            let next = nextIfValue(cleaned, after: idx)

            if result.process == nil,
               let match = extractLabeledValue(from: line, nextLine: next, prefixes: ["process", "processing", "method"]) {
                result.process = cleanTitleCaseIfShouting(match.value)
                consumedIndices.insert(idx)
                if match.usedNextLine { consumedIndices.insert(idx + 1) }
            }

            if result.altitude == nil,
               let match = extractLabeledValue(from: line, nextLine: next, prefixes: ["altitude", "elevation", "elev.", "elev"]) {
                result.altitude = match.value
                consumedIndices.insert(idx)
                if match.usedNextLine { consumedIndices.insert(idx + 1) }
            }

            if result.farmer == nil,
               let match = extractLabeledValue(
                from: line,
                nextLine: next,
                prefixes: ["producer", "farmer", "farm", "estate", "washing station", "station", "cooperative", "co-op", "grower"]
               ) {
                result.farmer = cleanTitleCaseIfShouting(match.value)
                consumedIndices.insert(idx)
                if match.usedNextLine { consumedIndices.insert(idx + 1) }
            }

            if result.variety == nil,
               let match = extractLabeledValue(from: line, nextLine: next, prefixes: ["variety", "varietal", "varieties", "cultivar"]) {
                result.variety = cleanTitleCaseIfShouting(match.value)
                consumedIndices.insert(idx)
                if match.usedNextLine { consumedIndices.insert(idx + 1) }
            }

            if result.tastingNotes == nil,
               let match = extractLabeledValue(
                from: line,
                nextLine: next,
                prefixes: ["tasting notes", "flavor notes", "flavour notes", "cup profile", "we taste", "notes", "flavors", "flavours", "taste"]
               ) {
                result.tastingNotes = normalizeTastingNotes(match.value)
                consumedIndices.insert(idx)
                if match.usedNextLine { consumedIndices.insert(idx + 1) }
            }

            if result.originRegion == nil,
               let match = extractLabeledValue(from: line, nextLine: next, prefixes: ["region", "subregion", "municipality", "zone", "area"]) {
                result.originRegion = cleanTitleCaseIfShouting(match.value)
                consumedIndices.insert(idx)
                if match.usedNextLine { consumedIndices.insert(idx + 1) }
            }

            if result.roastLevel == nil,
               let match = extractLabeledValue(from: line, nextLine: next, prefixes: ["roast level", "roast"]) {
                result.roastLevel = cleanTitleCaseIfShouting(match.value)
                consumedIndices.insert(idx)
                if match.usedNextLine { consumedIndices.insert(idx + 1) }
            }
        }

        // 3. Origin Country & Famous Coffee Regions (matches even without explicit labels!)
        let coffeeCountries = CountryFlag.topCoffeeCountries(locale: Locale(identifier: "en_US"))
        for country in coffeeCountries {
            if containsWholeWord(fullText, word: country.name) {
                result.originCountryCode = country.code
                break
            }
        }

        for (region, countryCode) in famousRegionToCountry {
            if containsWholeWord(fullText, word: region) {
                if result.originRegion == nil {
                    result.originRegion = region
                }
                if result.originCountryCode == nil {
                    result.originCountryCode = countryCode
                }
                break
            }
        }

        // 4. Process keyword fallback (ordered longest/most-specific first)
        if result.process == nil {
            for keyword in processKeywords {
                if fullText.localizedCaseInsensitiveContains(keyword) {
                    result.process = keyword
                    break
                }
            }
        }

        // 5. Altitude regex fallback (e.g. "1,950m", "1800-2100 masl", "2100 m.a.s.l.", "1,850 meters")
        if result.altitude == nil {
            result.altitude = extractAltitude(from: fullText)
        }

        // 6. Variety keyword fallback
        if result.variety == nil {
            let foundVarieties = varietyKeywords.filter { containsWholeWord(fullText, word: $0) }
            if !foundVarieties.isEmpty {
                result.variety = Array(foundVarieties.prefix(2)).joined(separator: ", ")
            }
        }

        // 7. Roast level & brew method hint fallback
        if result.roastLevel == nil {
            for level in roastLevelKeywords {
                if fullText.localizedCaseInsensitiveContains(level) {
                    result.roastLevel = level
                    break
                }
            }
        }
        let lowerFull = fullText.lowercased()
        if lowerFull.contains("for espresso") || lowerFull.contains("espresso roast") {
            result.brewMethod = "espresso"
        } else if lowerFull.contains("for filter") || lowerFull.contains("filter roast") || lowerFull.contains("pour over") {
            result.brewMethod = "pour over"
        }

        // 8. Farmer fallback ("Finca ...", "Hacienda ...", "... Cooperative")
        if result.farmer == nil {
            for (idx, line) in cleaned.enumerated() {
                let lower = line.lowercased()
                if lower.hasPrefix("finca ") || lower.hasPrefix("hacienda ") || lower.contains("cooperative") || lower.contains("washing station") {
                    result.farmer = cleanTitleCaseIfShouting(line)
                    consumedIndices.insert(idx)
                    break
                }
            }
        }

        // 9. Tasting notes fallback (line with 2+ known coffee flavor descriptors)
        if result.tastingNotes == nil {
            for (idx, line) in cleaned.enumerated() where !consumedIndices.contains(idx) {
                let hits = tastingFlavorVocabulary.filter { line.localizedCaseInsensitiveContains($0) }
                if hits.count >= 2 && line.count <= 90 {
                    result.tastingNotes = normalizeTastingNotes(line)
                    consumedIndices.insert(idx)
                    break
                }
            }
        }

        // 10. Bean Name heuristic (top unconsumed prominent line that isn't weight/barcode/URL)
        for (idx, line) in cleaned.enumerated() where !consumedIndices.contains(idx) {
            if isLikelyBeanName(line, result: result) {
                result.name = cleanTitleCaseIfShouting(line)
                break
            }
        }
        if result.name == nil, let region = result.originRegion {
            result.name = region
        }

        return result
    }

    // MARK: - Helpers & Coffee Dictionaries

    private static let famousRegionToCountry: [(String, String)] = [
        ("Yirgacheffe", "ET"), ("Gedeb", "ET"), ("Sidama", "ET"), ("Sidamo", "ET"), ("Guji", "ET"), ("Harrar", "ET"),
        ("Huila", "CO"), ("Cauca", "CO"), ("Tolima", "CO"), ("Antioquia", "CO"), ("Nariño", "CO"), ("Narino", "CO"), ("Quindío", "CO"), ("Caldas", "CO"),
        ("Sul de Minas", "BR"), ("Mogiana", "BR"), ("Cerrado", "BR"), ("Mantiqueira", "BR"),
        ("Nyeri", "KE"), ("Kirinyaga", "KE"), ("Murang'a", "KE"), ("Kiambu", "KE"), ("Embu", "KE"),
        ("Huehuetenango", "GT"), ("Antigua", "GT"), ("Atitlán", "GT"), ("Atitlan", "GT"), ("Acatenango", "GT"),
        ("Tarrazú", "CR"), ("Tarrazu", "CR"), ("West Valley", "CR"), ("Central Valley", "CR"),
        ("Boquete", "PA"), ("Volcán", "PA"), ("Volcan", "PA"),
        ("Santa Ana", "SV"), ("Ahuachapán", "SV"),
        ("Copán", "HN"), ("Marcala", "HN"), ("Santa Bárbara", "HN"),
        ("Cajamarca", "PE"), ("Cusco", "PE"), ("Amazonas", "PE"),
        ("Chiapas", "MX"), ("Oaxaca", "MX"), ("Veracruz", "MX"),
        ("Jinotega", "NI"), ("Matagalpa", "NI"),
        ("Nyamasheke", "RW"), ("Huye", "RW"),
        ("Kayanza", "BI"), ("Ngozi", "BI"),
        ("Sumatra", "ID"), ("Sulawesi", "ID"), ("Flores", "ID"), ("Java", "ID"),
        ("Haraz", "YE"), ("Kona", "US"), ("Yunnan", "CN"), ("Loja", "EC"), ("Caranavi", "BO"),
    ]

    private static let processKeywords: [String] = [
        "Thermal Shock Washed", "Thermal Shock Natural", "Thermal Shock",
        "Anaerobic Natural", "Anaerobic Washed", "Anaerobic Honey", "Anaerobic",
        "Carbonic Maceration", "Lactic Natural", "Lactic Washed",
        "Black Honey", "Red Honey", "Yellow Honey", "White Honey",
        "Wet Hulled", "Giling Basah", "Pulped Natural",
        "Double Washed", "Fully Washed", "Washed",
        "Natural", "Honey", "Swiss Water Decaf", "Sugarcane Decaf", "EA Decaf", "Decaf",
    ]

    private static let varietyKeywords: [String] = [
        "Pink Bourbon", "Red Bourbon", "Yellow Bourbon", "Orange Bourbon", "Bourbon",
        "Gesha", "Geisha", "Ethiopian Heirloom", "Heirloom",
        "SL28", "SL34", "SL-28", "SL-34",
        "Caturra", "Catuai", "Catuaí", "Pacamara", "Typica", "Castillo",
        "Sidra", "Wush Wush", "Chiroso", "Pacas", "Villa Sarchi", "Maragogype",
        "Mundo Novo", "Tabi", "Laurina", "Eugenioides", "Ruiru 11", "Batian", "Catimor",
    ]

    private static let roastLevelKeywords: [String] = [
        "Light-Medium", "Medium-Light", "Medium-Dark",
        "Ultra Light", "Nordic Light", "Light Roast", "Medium Roast", "Dark Roast",
        "Omni Roast", "Filter Roast", "Espresso Roast",
    ]

    private static let tastingFlavorVocabulary: [String] = [
        "peach", "bergamot", "jasmine", "floral", "chocolate", "cocoa", "caramel", "honey",
        "toffee", "molasses", "cherry", "berry", "blueberry", "strawberry", "raspberry", "blackberry",
        "citrus", "orange", "lemon", "lime", "grapefruit", "tangerine", "mandarin", "yuzu",
        "apple", "pear", "plum", "apricot", "nectarine", "mango", "guava", "papaya", "pineapple",
        "passionfruit", "lychee", "grape", "melon", "watermelon", "fig", "date", "raisin",
        "almond", "hazelnut", "walnut", "pecan", "peanut", "marzipan", "praline", "nougat",
        "vanilla", "cinnamon", "cardamom", "clove", "tea", "black tea", "oolong", "hibiscus",
        "rose", "lavender", "brown sugar", "cane sugar", "maple", "butterscotch", "jam", "wine",
    ]

    private static func nextIfValue(_ lines: [String], after idx: Int) -> String? {
        guard idx + 1 < lines.count else { return nil }
        let candidate = lines[idx + 1]
        // Don't consume the next line if it looks like another label ("Key: ...")
        if candidate.contains(":") { return nil }
        return candidate
    }

    private static func extractLabeledValue(
        from line: String,
        nextLine: String?,
        prefixes: [String]
    ) -> (value: String, usedNextLine: Bool)? {
        let lower = line.lowercased()
        for prefix in prefixes {
            if lower.hasPrefix(prefix) {
                let remainder = String(line.dropFirst(prefix.count))
                    .trimmingCharacters(in: CharacterSet(charactersIn: " :–—-|•·"))
                if !remainder.isEmpty {
                    return (remainder, false)
                }
                if let next = nextLine, !next.isEmpty {
                    return (next, true)
                }
            }
        }
        return nil
    }

    private static func extractAltitude(from text: String) -> String? {
        let pattern = #"(?i)\b\d{1},?\d{3}(?:\s*[-–—]\s*\d{1},?\d{3})?\s*(?:m\.?a\.?s\.?l\.?|meters|metres|ft|m)\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              let swiftRange = Range(match.range, in: text) else {
            return nil
        }
        return String(text[swiftRange]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func containsWholeWord(_ text: String, word: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: word)
        let pattern = "(?i)\\b\(escaped)\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return text.localizedCaseInsensitiveContains(word)
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.firstMatch(in: text, range: range) != nil
    }

    private static func isLikelyBeanName(_ line: String, result: ExtractedMetadata) -> Bool {
        let lower = line.lowercased()
        if line.count < 3 || line.count > 44 { return false }
        if lower.contains("net wt") || lower.contains("whole bean") || lower.contains("ground coffee")
            || lower.contains("250g") || lower.contains("340g") || lower.contains("12 oz") || lower.contains("8.8 oz")
            || lower.contains("www.") || lower.contains(".com") || lower.contains("@")
            || lower.contains("roasted on") || lower.contains("best by") || lower.contains("single origin") {
            return false
        }
        // Skip pure numeric lines (barcodes, weights, dates)
        if line.filter(\.isLetter).count < 3 { return false }
        // Skip if identical to country name alone
        if let code = result.originCountryCode,
           CountryFlag.countryName(for: code, locale: Locale(identifier: "en_US")).caseInsensitiveCompare(line) == .orderedSame {
            return false
        }
        return true
    }

    private static func normalizeTastingNotes(_ text: String) -> String {
        let separators = CharacterSet(charactersIn: ",•·/|")
        let parts = text
            .components(separatedBy: separators)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return cleanTitleCaseIfShouting(parts.joined(separator: ", "))
    }

    private static func cleanTitleCaseIfShouting(_ text: String) -> String {
        let letters = text.filter(\.isLetter)
        guard !letters.isEmpty, letters.allSatisfy(\.isUppercase) else {
            return text
        }
        return text.localizedCapitalized
    }

    private static func cgImageOrientation(from orientation: UIImage.Orientation) -> CGImagePropertyOrientation {
        switch orientation {
        case .up: .up
        case .down: .down
        case .left: .left
        case .right: .right
        case .upMirrored: .upMirrored
        case .downMirrored: .downMirrored
        case .leftMirrored: .leftMirrored
        case .rightMirrored: .rightMirrored
        @unknown default: .up
        }
    }
}
