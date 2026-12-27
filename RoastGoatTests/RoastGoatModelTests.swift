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

        // Verify seeded Cafes (visited + uncharted), stackable CafeFilter, multi-location group, and upgrade flow
        let allSeededCafes = try context.fetch(FetchDescriptor<Cafe>())
        let cafes = allSeededCafes.filter { !$0.isUncharted }
        let uncharted = allSeededCafes.filter { $0.isUncharted }
        XCTAssertEqual(cafes.count, 4)
        XCTAssertEqual(uncharted.count, 2)

        // Upgrading an Uncharted spot preserves metadata and flips it into visited Cafes
        if let prolog = uncharted.first(where: { $0.name.contains("Prolog") }) {
            prolog.isUncharted = false
            prolog.ratingTier = .goat
            try context.save()
            let updatedVisited = try context.fetch(FetchDescriptor<Cafe>()).filter { !$0.isUncharted }
            XCTAssertEqual(updatedVisited.count, 5)
            // Restore for subsequent assertions
            prolog.isUncharted = true
            prolog.ratingTier = nil
            try context.save()
        }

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

    func testBeanBagScannerExtractsCoffeeMetadata() {
        let labelLines = [
            "SEY COFFEE",
            "Worka Sakaro",
            "ETHIOPIA",
            "Region: Gedeb",
            "Producer: Worka Cooperative",
            "Process: Washed",
            "Variety: Ethiopian Heirloom",
            "Altitude: 2,100m",
            "Tasting Notes: White Peach, Bergamot, Jasmine",
            "Light Roast",
            "250g Whole Bean",
        ]

        let parsed = BeanBagScanner.parse(lines: labelLines, knownRoasterNames: ["SEY Coffee", "La Cabra"])
        XCTAssertEqual(parsed.roasterName, "SEY Coffee")
        XCTAssertEqual(parsed.name, "Worka Sakaro")
        XCTAssertEqual(parsed.originCountryCode, "ET")
        XCTAssertEqual(parsed.originRegion, "Gedeb")
        XCTAssertEqual(parsed.farmer, "Worka Cooperative")
        XCTAssertEqual(parsed.process, "Washed")
        XCTAssertEqual(parsed.variety, "Ethiopian Heirloom")
        XCTAssertEqual(parsed.altitude, "2,100m")
        XCTAssertEqual(parsed.tastingNotes, "White Peach, Bergamot, Jasmine")
        XCTAssertEqual(parsed.roastLevel, "Light Roast")

        // Also test unstructured bag text (no colons, infers Colombia from "Huila" + Pink Bourbon + altitude)
        let unstructured = [
            "DAK COFFEE ROASTERS",
            "Finca El Paraiso",
            "Huila",
            "Thermal Shock Washed",
            "Pink Bourbon",
            "1,950 masl",
            "Guava · Strawberry · Lime",
        ]
        let parsed2 = BeanBagScanner.parse(lines: unstructured)
        XCTAssertEqual(parsed2.roasterName, "Dak Coffee Roasters")
        XCTAssertEqual(parsed2.originCountryCode, "CO")
        XCTAssertEqual(parsed2.originRegion, "Huila")
        XCTAssertEqual(parsed2.process, "Thermal Shock Washed")
        XCTAssertEqual(parsed2.variety, "Pink Bourbon")
        XCTAssertEqual(parsed2.altitude, "1,950 masl")
        XCTAssertEqual(parsed2.tastingNotes, "Guava, Strawberry, Lime")
    }

    func testSubDeckCollectionsAndPalettes() throws {
        // Verify curated palette catalog (10 palettes, Espresso Bar removed)
        XCTAssertEqual(RoastColorScheme.allPalettes.count, 10)
        XCTAssertFalse(RoastColorScheme.allPalettes.contains { $0.id == "espresso_bar" })
        XCTAssertTrue(RoastColorScheme.allPalettes.contains { $0.id == "cafe_de_la_vie" })
        XCTAssertTrue(RoastColorScheme.allPalettes.contains { $0.id == "tapenade_spice" })
        XCTAssertTrue(RoastColorScheme.allPalettes.contains { $0.id == "old_lace_peach" })

        let container = try PersistenceController.makeInMemoryContainer()
        let context = container.mainContext

        let sey = Roaster(name: "SEY Coffee", location: "Brooklyn, NY", hasCoffeeShop: true)
        context.insert(sey)

        let b1 = Bean(name: "Worka Sakaro", originCountryCode: "ET", originRegion: "Gedeb", process: "Washed", ratingTier: .goat, roaster: sey)
        let b2 = Bean(name: "Chelbesa", originCountryCode: "ET", originRegion: "Gedeb", process: "Natural", ratingTier: .dope, roaster: sey)
        let c1 = Cafe(name: "SEY Coffee", city: "New York", neighborhood: "Bushwick", countryCode: "US", ratingTier: .goat, roaster: sey)
        let c2 = Cafe(name: "La Cabra", city: "New York", neighborhood: "East Village", countryCode: "US", ratingTier: .dope)
        context.insert(b1)
        context.insert(b2)
        context.insert(c1)
        context.insert(c2)
        try context.save()

        let cityDeck = SubDeckCollection.forCity("New York", cafes: [c1, c2])
        XCTAssertEqual(cityDeck.title, "New York")
        XCTAssertEqual(cityDeck.entries.count, 2)
        XCTAssertEqual(cityDeck.entries.first?.title, "SEY Coffee")

        let regionDeck = SubDeckCollection.forOriginRegion("Gedeb", countryCode: "ET", beans: [b1, b2])
        XCTAssertEqual(regionDeck.title, "Gedeb")
        XCTAssertEqual(regionDeck.entries.count, 2)

        let roasterDeck = SubDeckCollection.forRoaster(sey)
        XCTAssertEqual(roasterDeck.title, "SEY Coffee")
        XCTAssertEqual(roasterDeck.entries.count, 3)
    }

    func testGoogleAndAppleMapsLinkParsing() throws {
        // 1. Google Maps full place URL with exact !3d...!4d... pin (overrides @viewport)
        let googleURL = try XCTUnwrap(URL(string: "https://www.google.com/maps/place/SEY+Coffee/@40.705000,-73.932000,17z/data=!3m1!4b1!4m6!3m5!1s0x89c25c0!8m2!3d40.705324!4d-73.932425"))
        XCTAssertTrue(CafeMapService.isMapsLink(googleURL.absoluteString))
        let parsedGoogle = CafeMapService.parseMapsURL(googleURL)
        XCTAssertEqual(parsedGoogle.name, "SEY Coffee")
        XCTAssertEqual(parsedGoogle.latitude ?? 0, 40.705324, accuracy: 0.0001)
        XCTAssertEqual(parsedGoogle.longitude ?? 0, -73.932425, accuracy: 0.0001)

        // 2. Apple Maps share link with q, address, and ll
        let appleURL = try XCTUnwrap(URL(string: "https://maps.apple.com/?address=18%20Grattan%20St,%20Brooklyn,%20NY&ll=40.705324,-73.932425&q=SEY%20Coffee"))
        XCTAssertTrue(CafeMapService.isMapsLink(appleURL.absoluteString))
        let parsedApple = CafeMapService.parseMapsURL(appleURL)
        XCTAssertEqual(parsedApple.name, "SEY Coffee")
        XCTAssertEqual(parsedApple.address, "18 Grattan St, Brooklyn, NY")
        XCTAssertEqual(parsedApple.latitude ?? 0, 40.705324, accuracy: 0.0001)
        XCTAssertEqual(parsedApple.longitude ?? 0, -73.932425, accuracy: 0.0001)

        // 3. Multi-line Google Maps iPhone share text with short goo.gl link
        let sharedClipboard = "Prolog Coffee Bar\nhttps://maps.app.goo.gl/xyz123ABC"
        XCTAssertTrue(CafeMapService.isMapsLink(sharedClipboard))
        XCTAssertEqual(CafeMapService.extractMapsURL(from: sharedClipboard)?.host, "maps.app.goo.gl")
    }
}
