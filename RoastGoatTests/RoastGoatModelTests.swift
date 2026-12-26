import Foundation
import SwiftData
import XCTest
@testable import RoastGoat

@MainActor
final class RoastGoatModelTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext!

    override func setUpWithError() throws {
        container = try PersistenceController.makeInMemoryContainer()
        context = container.mainContext
    }

    override func tearDownWithError() throws {
        container = nil
        context = nil
    }

    func testRatingTierOrderingAndLabels() {
        XCTAssertLessThan(RatingTier.woat, .nope)
        XCTAssertLessThan(RatingTier.nope, .mid)
        XCTAssertLessThan(RatingTier.mid, .dope)
        XCTAssertLessThan(RatingTier.dope, .goat)

        XCTAssertEqual(RatingTier.woat.label, "WOAT")
        XCTAssertEqual(RatingTier.nope.label, "NOPE")
        XCTAssertEqual(RatingTier.mid.label, "MID")
        XCTAssertEqual(RatingTier.dope.label, "DOPE")
        XCTAssertEqual(RatingTier.goat.label, "GOAT")
    }

    func testCountryFlagAndAlphabeticalSorting() {
        XCTAssertEqual(CountryFlag.emoji(for: "et"), "🇪🇹")
        XCTAssertEqual(CountryFlag.emoji(for: "CO"), "🇨🇴")
        XCTAssertEqual(CountryFlag.emoji(for: "invalid"), "")

        let countries = CountryFlag.allCountriesSorted(locale: Locale(identifier: "en_US"))
        XCTAssertFalse(countries.isEmpty)
        XCTAssertTrue(countries.contains { $0.code == "ET" && $0.flag == "🇪🇹" })

        // Top coffee origins are prioritized at the top
        let topCoffee = CountryFlag.topCoffeeCountries(locale: Locale(identifier: "en_US"))
        XCTAssertEqual(topCoffee.first?.code, "ET")
        XCTAssertTrue(topCoffee.prefix(5).map(\.code).contains("CO"))
        XCTAssertTrue(topCoffee.prefix(5).map(\.code).contains("BR"))

        // Search works by country name AND by famous coffee region
        let huilaResults = CountryFlag.searchOrigins(query: "Huila", locale: Locale(identifier: "en_US"))
        XCTAssertEqual(huilaResults.coffeeOrigins.first?.code, "CO")

        let ethiopiaResults = CountryFlag.searchOrigins(query: "eth", locale: Locale(identifier: "en_US"))
        XCTAssertEqual(ethiopiaResults.coffeeOrigins.first?.code, "ET")

        // Export postmark metadata for OriginStampView
        XCTAssertEqual(CountryFlag.exportCode(for: "ET"), "ETH")
        XCTAssertEqual(CountryFlag.latitudeTag(for: "ET"), "09°N")
        XCTAssertEqual(CountryFlag.exportCode(for: "CO"), "COL")
        XCTAssertEqual(CountryFlag.latitudeTag(for: "BR"), "14°S")
    }

    func testBeanRoasterCafeRelationshipsAndCascadeDelete() throws {
        let roaster = Roaster(
            name: "Sey Coffee",
            location: "Brooklyn, NY",
            story: "Light-roast micro-roaster in Bushwick.",
            hasCoffeeShop: true
        )
        let cafe = Cafe(
            name: "Sey Coffee",
            city: "New York",
            neighborhood: "Bushwick",
            countryCode: "US",
            latitude: 40.7054,
            longitude: -73.9324,
            vibes: ["sit-in", "hang out"],
            favoriteDrinks: ["oat capp", "espresso tonic"],
            ratingTier: .goat,
            roaster: roaster
        )
        let bean = Bean(
            name: "Worka Sakaro",
            originCountryCode: "ET",
            originRegion: "Gedeb",
            process: "Washed",
            altitude: "2100m",
            farmer: "Worka Cooperative",
            brewMethod: "espresso",
            grindSize: "2.4",
            doseInGrams: 18.0,
            yieldGrams: 45.0,
            shotTimeSeconds: 31.0,
            preInfusionSeconds: 6.0,
            ratingTier: .goat,
            roaster: roaster,
            taggedCafe: cafe
        )
        let note = BrewNote(text: "Sweet floral finish at 1:2.5 ratio.", bean: bean)

        context.insert(roaster)
        context.insert(cafe)
        context.insert(bean)
        context.insert(note)
        try context.save()

        let fetchedBeans = try context.fetch(FetchDescriptor<Bean>())
        XCTAssertEqual(fetchedBeans.count, 1)
        XCTAssertEqual(fetchedBeans.first?.roaster?.name, "Sey Coffee")
        XCTAssertEqual(fetchedBeans.first?.taggedCafe?.neighborhood, "Bushwick")
        XCTAssertEqual(fetchedBeans.first?.sortedBrewNotes.count, 1)
        XCTAssertEqual(fetchedBeans.first?.originFlag, "🇪🇹")

        // Deleting a Bean cascades to its BrewNotes while preserving the Roaster and Cafe.
        context.delete(bean)
        try context.save()

        XCTAssertEqual(try context.fetch(FetchDescriptor<BrewNote>()).count, 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Roaster>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Cafe>()).count, 1)
    }

    func testBeanMadLibsReviewRendering() {
        let bean = Bean(
            name: "Pink Bourbon",
            brewMethod: "espresso",
            ratingTier: .goat,
            reviewExperienceAdj: "electric",
            reviewFlavor1: "bright grapefruit",
            reviewFlavor2Sweetness: "candied peach",
            reviewFlavor3: "silky jasmine",
            reviewOverallAdj: "unforgettable"
        )

        XCTAssertEqual(
            bean.renderedMadLibsReview,
            "With this bag of beans, you will have an electric drinking experience! The flavors are bright grapefruit, candied peach, and silky jasmine. If you're searching for an espresso that is unforgettable, look no further! This was a GOAT coffee."
        )

        bean.reviewExperienceAdj = "bright"
        bean.brewMethod = "pour over"
        XCTAssertEqual(
            bean.renderedMadLibsReview,
            "With this bag of beans, you will have a bright drinking experience! The flavors are bright grapefruit, candied peach, and silky jasmine. If you're searching for a pour over that is unforgettable, look no further! This was a GOAT coffee."
        )

        bean.ratingTier = nil
        XCTAssertNil(bean.renderedMadLibsReview)
    }

    func testCafeMadLibsReviewRendering() {
        let cafe = Cafe(
            name: "La Cabra",
            city: "New York",
            neighborhood: "East Village",
            ratingTier: .dope,
            reviewFeelingNoun: "calm",
            reviewAtmosphereAdj: "minimalist",
            reviewBaristaAdj1: "warm",
            reviewBaristaAdj2: "Dialed-in",
            reviewDrinkFreq: "consistently",
            reviewDrinkAdj: "velvety",
            reviewComeHereVerbPhrase: "grab a cardamom bun and people-watch"
        )

        XCTAssertEqual(
            cafe.renderedMadLibsReview,
            "Walking into La Cabra, you feel a sense of calm. The atmosphere is minimalist. Baristas are warm and Dialed-in. Drinks are consistently velvety. Come here to grab a cardamom bun and people-watch. This cafe is a DOPE spot!"
        )
    }

    func testStackableBeanFiltersAndSampleSeeder() throws {
        SampleDataSeeder.seedSampleRoasts(into: context)
        try context.save()

        let beans = try context.fetch(FetchDescriptor<Bean>())
        XCTAssertEqual(beans.count, 4)

        var filter = BeanFilter()
        XCTAssertFalse(filter.isActive)
        XCTAssertEqual(filter.apply(to: beans).count, 4)

        // Stack Origin (Ethiopia + Colombia)
        filter.originCountryCodes = ["ET", "CO"]
        XCTAssertEqual(filter.apply(to: beans).count, 2)

        // Narrow further by stacking Rating = GOAT
        filter.ratings = [.goat]
        let narrowed = filter.apply(to: beans)
        XCTAssertEqual(narrowed.count, 1)
        XCTAssertEqual(narrowed.first?.name, "Worka Sakaro")
        XCTAssertEqual(filter.activeCount, 3)

        filter.clearAll()
        XCTAssertFalse(filter.isActive)
        XCTAssertEqual(filter.apply(to: beans).count, 4)

        // Verify seeded Cafes, stackable CafeFilter, multi-location group, and CityStamp codes
        let cafes = try context.fetch(FetchDescriptor<Cafe>())
        XCTAssertEqual(cafes.count, 4)

        let laCabraLocations = cafes.filter { $0.locationGroupID == "la-cabra" }
        XCTAssertEqual(laCabraLocations.count, 2)

        var cafeFilter = CafeFilter()
        cafeFilter.cities = ["New York"]
        XCTAssertEqual(cafeFilter.apply(to: cafes).count, 3)

        cafeFilter.vibes = ["sit-in", "hang out"]
        XCTAssertEqual(cafeFilter.apply(to: cafes).count, 2)

        cafeFilter.ratings = [.goat]
        let topNycHangout = cafeFilter.apply(to: cafes)
        XCTAssertEqual(topNycHangout.count, 1)
        XCTAssertEqual(topNycHangout.first?.name, "SEY Coffee")

        XCTAssertEqual(CityStampView.code(for: "New York"), "NYC")
        XCTAssertEqual(CityStampView.code(for: "Amsterdam"), "AMS")
        XCTAssertEqual(CityStampView.code(for: "Copenhagen"), "CPH")

        // Verify metadata geocoding queries for Cafe & Roaster
        let unpinnedCafe = Cafe(name: "Prolog Coffee", city: "Copenhagen", neighborhood: "Vesterbro", countryCode: "DK")
        let cafeQueries = LocationResolver.metadataQueries(for: unpinnedCafe)
        XCTAssertEqual(cafeQueries.first, "Prolog Coffee, Vesterbro, Copenhagen, Denmark")

        let unpinnedRoaster = Roaster(name: "Tim Wendelboe", location: "Oslo, Norway")
        let roasterQueries = LocationResolver.metadataQueries(for: unpinnedRoaster)
        XCTAssertEqual(roasterQueries, ["Tim Wendelboe, Oslo, Norway", "Oslo, Norway"])
    }
}
