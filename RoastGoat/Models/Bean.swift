import Foundation
import SwiftData

/// A logged bag of coffee beans, its brew recipe, and its Mad Libs review.
/// Designed for CloudKit private database sync.
@Model
final class Bean {
    var id: UUID = UUID()

    // MARK: - Info
    var name: String = ""
    /// ISO 3166-1 alpha-2 country code (e.g. "ET", "CO", "BR") for flag & alphabetical sorting.
    var originCountryCode: String = ""
    var originRegion: String = ""
    var process: String = ""
    var altitude: String = ""
    var farmer: String = ""
    var roastLevel: String = ""
    var variety: String = ""
    var tastingNotes: String = ""

    @Attribute(.externalStorage)
    var bagPhotoData: Data?

    // MARK: - Recipe (Brew Process)
    var brewMethod: String = ""
    var grindSize: String = ""
    var doseInGrams: Double?
    var yieldGrams: Double?
    var shotTimeSeconds: Double?
    var preInfusionSeconds: Double?

    // MARK: - Rating & Mad Libs Review
    var ratingTierRaw: String = ""
    var reviewExperienceAdj: String = ""
    var reviewFlavor1: String = ""
    var reviewFlavor2Sweetness: String = ""
    var reviewFlavor3: String = ""
    var reviewOverallAdj: String = ""

    // MARK: - Timestamps
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // MARK: - Relationships (optional for CloudKit compatibility)
    var roaster: Roaster?
    var taggedCafe: Cafe?

    @Relationship(deleteRule: .cascade, inverse: \BrewNote.bean)
    var brewNotes: [BrewNote]?

    init(
        id: UUID = UUID(),
        name: String = "",
        originCountryCode: String = "",
        originRegion: String = "",
        process: String = "",
        altitude: String = "",
        farmer: String = "",
        roastLevel: String = "",
        variety: String = "",
        tastingNotes: String = "",
        bagPhotoData: Data? = nil,
        brewMethod: String = "",
        grindSize: String = "",
        doseInGrams: Double? = nil,
        yieldGrams: Double? = nil,
        shotTimeSeconds: Double? = nil,
        preInfusionSeconds: Double? = nil,
        ratingTier: RatingTier? = nil,
        reviewExperienceAdj: String = "",
        reviewFlavor1: String = "",
        reviewFlavor2Sweetness: String = "",
        reviewFlavor3: String = "",
        reviewOverallAdj: String = "",
        roaster: Roaster? = nil,
        taggedCafe: Cafe? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.originCountryCode = originCountryCode.uppercased()
        self.originRegion = originRegion
        self.process = process
        self.altitude = altitude
        self.farmer = farmer
        self.roastLevel = roastLevel
        self.variety = variety
        self.tastingNotes = tastingNotes
        self.bagPhotoData = bagPhotoData
        self.brewMethod = brewMethod
        self.grindSize = grindSize
        self.doseInGrams = doseInGrams
        self.yieldGrams = yieldGrams
        self.shotTimeSeconds = shotTimeSeconds
        self.preInfusionSeconds = preInfusionSeconds
        self.ratingTierRaw = ratingTier?.rawValue ?? ""
        self.reviewExperienceAdj = reviewExperienceAdj
        self.reviewFlavor1 = reviewFlavor1
        self.reviewFlavor2Sweetness = reviewFlavor2Sweetness
        self.reviewFlavor3 = reviewFlavor3
        self.reviewOverallAdj = reviewOverallAdj
        self.roaster = roaster
        self.taggedCafe = taggedCafe
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var ratingTier: RatingTier? {
        get { RatingTier(rawValue: ratingTierRaw) }
        set { ratingTierRaw = newValue?.rawValue ?? "" }
    }

    var originFlag: String {
        CountryFlag.emoji(for: originCountryCode)
    }

    var originCountryName: String {
        CountryFlag.countryName(for: originCountryCode)
    }

    var originDisplay: String {
        let parts = [originCountryName, originRegion].filter { !$0.isEmpty }
        return parts.joined(separator: " – ")
    }

    var sortedBrewNotes: [BrewNote] {
        (brewNotes ?? []).sorted { $0.createdAt > $1.createdAt }
    }

    /// Renders the Roasts + Recipes Mad Libs review when all required fields are filled.
    var renderedMadLibsReview: String? {
        let exp = reviewExperienceAdj.trimmed
        let f1 = reviewFlavor1.trimmed
        let f2 = reviewFlavor2Sweetness.trimmed
        let f3 = reviewFlavor3.trimmed
        let method = brewMethod.trimmed
        let overall = reviewOverallAdj.trimmed
        guard
            !exp.isEmpty,
            !f1.isEmpty,
            !f2.isEmpty,
            !f3.isEmpty,
            !method.isEmpty,
            !overall.isEmpty,
            let rating = ratingTier
        else {
            return nil
        }

        let expArticle = Self.indefiniteArticle(for: exp)
        let methodArticle = Self.indefiniteArticle(for: method)

        return "With this bag of beans, you will have \(expArticle) \(exp) drinking experience! The flavors are \(f1), \(f2), and \(f3). If you're searching for \(methodArticle) \(method) that is \(overall), look no further! This was a \(rating.label) coffee."
    }

    static func indefiniteArticle(for word: String) -> String {
        guard let first = word.trimmed.lowercased().first else { return "a" }
        return ["a", "e", "i", "o", "u"].contains(first) ? "an" : "a"
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
