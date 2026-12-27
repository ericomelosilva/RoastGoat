import Foundation
import SwiftData

/// A logged coffee shop with city/neighborhood, vibes, favorite drinks, map coordinates,
/// multi-location grouping, and a Mad Libs review. Designed for CloudKit private sync.
@Model
final class Cafe {
    var id: UUID = UUID()

    /// `true` for Uncharted wishlist cafes you haven't visited yet (can be upgraded seamlessly to full Cafe cards).
    var isUncharted: Bool = false
    /// Lightweight notes for Uncharted cafes (e.g. why it's on your radar, who recommended it).
    var wishlistNotes: String = ""

    // MARK: - Core Details
    var name: String = ""
    var city: String = ""
    var neighborhood: String = ""
    var countryCode: String = ""
    var websiteURL: String = ""

    // MARK: - Map Coordinates (Apple MapKit)
    var latitude: Double?
    var longitude: Double?

    // MARK: - Media
    @Attribute(.externalStorage)
    var shopPhotoData: Data?

    @Attribute(.externalStorage)
    var logoData: Data?

    // MARK: - Expandable Tags
    var vibes: [String] = []
    var favoriteDrinks: [String] = []

    /// Shared identifier linking multiple locations of the same cafe brand.
    var locationGroupID: String = ""

    // MARK: - Rating & Mad Libs Review
    var ratingTierRaw: String = ""
    var reviewFeelingNoun: String = ""
    var reviewAtmosphereAdj: String = ""
    var reviewBaristaAdj1: String = ""
    var reviewBaristaAdj2: String = ""
    var reviewDrinkFreq: String = ""
    var reviewDrinkAdj: String = ""
    var reviewComeHereVerbPhrase: String = ""

    // MARK: - Timestamps
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    // MARK: - Relationships (optional for CloudKit compatibility)
    var roaster: Roaster?

    @Relationship(deleteRule: .nullify, inverse: \Bean.taggedCafe)
    var taggedBeans: [Bean]?

    init(
        id: UUID = UUID(),
        isUncharted: Bool = false,
        wishlistNotes: String = "",
        name: String = "",
        city: String = "",
        neighborhood: String = "",
        countryCode: String = "",
        websiteURL: String = "",
        latitude: Double? = nil,
        longitude: Double? = nil,
        shopPhotoData: Data? = nil,
        logoData: Data? = nil,
        vibes: [String] = [],
        favoriteDrinks: [String] = [],
        locationGroupID: String = "",
        ratingTier: RatingTier? = nil,
        reviewFeelingNoun: String = "",
        reviewAtmosphereAdj: String = "",
        reviewBaristaAdj1: String = "",
        reviewBaristaAdj2: String = "",
        reviewDrinkFreq: String = "",
        reviewDrinkAdj: String = "",
        reviewComeHereVerbPhrase: String = "",
        roaster: Roaster? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.isUncharted = isUncharted
        self.wishlistNotes = wishlistNotes
        self.name = name
        self.city = city
        self.neighborhood = neighborhood
        self.countryCode = countryCode.uppercased()
        self.websiteURL = websiteURL
        self.latitude = latitude
        self.longitude = longitude
        self.shopPhotoData = shopPhotoData
        self.logoData = logoData
        self.vibes = vibes
        self.favoriteDrinks = favoriteDrinks
        self.locationGroupID = locationGroupID
        self.ratingTierRaw = ratingTier?.rawValue ?? ""
        self.reviewFeelingNoun = reviewFeelingNoun
        self.reviewAtmosphereAdj = reviewAtmosphereAdj
        self.reviewBaristaAdj1 = reviewBaristaAdj1
        self.reviewBaristaAdj2 = reviewBaristaAdj2
        self.reviewDrinkFreq = reviewDrinkFreq
        self.reviewDrinkAdj = reviewDrinkAdj
        self.reviewComeHereVerbPhrase = reviewComeHereVerbPhrase
        self.roaster = roaster
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var ratingTier: RatingTier? {
        get { RatingTier(rawValue: ratingTierRaw) }
        set { ratingTierRaw = newValue?.rawValue ?? "" }
    }

    var hasCoordinates: Bool {
        latitude != nil && longitude != nil
    }

    var cityNeighborhoodDisplay: String {
        let parts = [city, neighborhood].filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return parts.joined(separator: " – ")
    }

    var countryFlag: String {
        CountryFlag.emoji(for: countryCode)
    }

    /// Renders the Cafe Mad Libs review when all required fields are filled.
    var renderedMadLibsReview: String? {
        let cafeName = name.trimmed
        let feeling = reviewFeelingNoun.trimmed
        let atmosphere = reviewAtmosphereAdj.trimmed
        let barista1 = reviewBaristaAdj1.trimmed
        let barista2 = reviewBaristaAdj2.trimmed
        let drinkFreq = reviewDrinkFreq.trimmed
        let drinkAdj = reviewDrinkAdj.trimmed
        let verbPhrase = reviewComeHereVerbPhrase.trimmed
        guard
            !cafeName.isEmpty,
            !feeling.isEmpty,
            !atmosphere.isEmpty,
            !barista1.isEmpty,
            !barista2.isEmpty,
            !drinkFreq.isEmpty,
            !drinkAdj.isEmpty,
            !verbPhrase.isEmpty,
            let rating = ratingTier
        else {
            return nil
        }

        return "Walking into \(cafeName), you feel a sense of \(feeling). The atmosphere is \(atmosphere). Baristas are \(barista1) and \(barista2). Drinks are \(drinkFreq) \(drinkAdj). Come here to \(verbPhrase). This cafe is a \(rating.label) spot!"
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
