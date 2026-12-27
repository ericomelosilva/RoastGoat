import Foundation
import SwiftData

/// Optional starter data so users can immediately explore both the Roasts + Recipes deck
/// and the Cafes deck (including multi-location links, MapKit pins, and Roaster Profiles).
enum SampleDataSeeder {
    static func seedSampleRoasts(into context: ModelContext) {
        let sey = Roaster(
            name: "SEY Coffee",
            location: "Brooklyn, NY",
            story: "Nordic-inspired micro-roaster in Bushwick focused on terroir-driven light roasts.",
            hasCoffeeShop: true,
            latitude: 40.7054,
            longitude: -73.9324
        )
        let laCabra = Roaster(
            name: "La Cabra",
            location: "Aarhus, Denmark",
            story: "Bright, clean roasting philosophy with bakeries & cafes across Copenhagen and NYC.",
            hasCoffeeShop: true,
            latitude: 56.1572,
            longitude: 10.2107
        )
        let onyx = Roaster(
            name: "Onyx Coffee Lab",
            location: "Rogers, AR",
            story: "Transparent sourcing and competition-level roasting from Northwest Arkansas.",
            hasCoffeeShop: true,
            latitude: 36.3320,
            longitude: -94.1185
        )
        let dak = Roaster(
            name: "DAK Coffee Roasters",
            location: "Amsterdam, Netherlands",
            story: "Playful specialty roaster famous for experimental fermentations and bright filter roasts.",
            hasCoffeeShop: true,
            latitude: 52.3688,
            longitude: 4.8615
        )

        // Starter Cafes (including multi-location La Cabra NYC locations!)
        let seyCafe = Cafe(
            name: "SEY Coffee",
            city: "New York",
            neighborhood: "Bushwick",
            countryCode: "US",
            websiteURL: "https://www.seycoffee.com",
            latitude: 40.7054,
            longitude: -73.9324,
            vibes: ["sit-in", "hang out", "sunlit"],
            favoriteDrinks: ["oat capp", "washed espresso"],
            locationGroupID: "sey-coffee",
            ratingTier: .goat,
            reviewFeelingNoun: "calm focus",
            reviewAtmosphereAdj: "bright and airy",
            reviewBaristaAdj1: "thoughtful",
            reviewBaristaAdj2: "unhurried",
            reviewDrinkFreq: "always",
            reviewDrinkAdj: "luminous",
            reviewComeHereVerbPhrase: "sip a single-origin espresso under the skylights",
            roaster: sey,
            createdAt: Date().addingTimeInterval(-3600 * 24 * 1)
        )

        let laCabraEV = Cafe(
            name: "La Cabra East Village",
            city: "New York",
            neighborhood: "East Village",
            countryCode: "US",
            websiteURL: "https://www.lacabra.dk",
            latitude: 40.7282,
            longitude: -73.9845,
            vibes: ["take-away", "tiny", "bakery"],
            favoriteDrinks: ["oat capp", "cardamom bun", "hand-brewed filter"],
            locationGroupID: "la-cabra",
            ratingTier: .dope,
            reviewFeelingNoun: "cozy Danish warmth",
            reviewAtmosphereAdj: "minimalist and bustling",
            reviewBaristaAdj1: "warm",
            reviewBaristaAdj2: "dialed-in",
            reviewDrinkFreq: "consistently",
            reviewDrinkAdj: "silky",
            reviewComeHereVerbPhrase: "grab a cardamom bun and people-watch on 2nd Ave",
            roaster: laCabra,
            createdAt: Date().addingTimeInterval(-3600 * 24 * 3)
        )

        let laCabraSoho = Cafe(
            name: "La Cabra SoHo",
            city: "New York",
            neighborhood: "SoHo",
            countryCode: "US",
            websiteURL: "https://www.lacabra.dk",
            latitude: 40.7224,
            longitude: -73.9985,
            vibes: ["sit-in", "hang out", "bakery"],
            favoriteDrinks: ["oat capp", "espresso tonic"],
            locationGroupID: "la-cabra",
            ratingTier: .dope,
            reviewFeelingNoun: "quiet luxury",
            reviewAtmosphereAdj: "warm and woody",
            reviewBaristaAdj1: "friendly",
            reviewBaristaAdj2: "precise",
            reviewDrinkFreq: "reliably",
            reviewDrinkAdj: "balanced",
            reviewComeHereVerbPhrase: "linger with a pour over after a morning walk",
            roaster: laCabra,
            createdAt: Date().addingTimeInterval(-3600 * 24 * 5)
        )

        let dakCafe = Cafe(
            name: "DAK Showroom",
            city: "Amsterdam",
            neighborhood: "De Baarsjes",
            countryCode: "NL",
            websiteURL: "https://www.dakcoffeeroasters.com",
            latitude: 52.3688,
            longitude: 4.8615,
            vibes: ["sit-in", "hang out", "experimental"],
            favoriteDrinks: ["milky cake cortado", "cold drip"],
            locationGroupID: "dak-coffee",
            ratingTier: .goat,
            reviewFeelingNoun: "curious excitement",
            reviewAtmosphereAdj: "playful and design-forward",
            reviewBaristaAdj1: "passionate",
            reviewBaristaAdj2: "nerdy",
            reviewDrinkFreq: "always",
            reviewDrinkAdj: "wildly aromatic",
            reviewComeHereVerbPhrase: "taste experimental lots straight from the roaster",
            roaster: dak,
            createdAt: Date().addingTimeInterval(-3600 * 24 * 8)
        )

        // Starter Uncharted Cafes (wishlist spots not yet visited)
        let prolog = Cafe(
            isUncharted: true,
            wishlistNotes: "Everyone raves about their Vesterbro corner vibe and light Nordic espresso.",
            name: "Prolog Coffee Bar",
            city: "Copenhagen",
            neighborhood: "Kødbyen",
            countryCode: "DK",
            latitude: 55.6697,
            longitude: 12.5608,
            vibes: ["sit-in", "sunlit"],
            favoriteDrinks: ["seasonal espresso", "oat cortado"],
            createdAt: Date().addingTimeInterval(-3600 * 24 * 2)
        )

        let glitch = Cafe(
            isUncharted: true,
            wishlistNotes: "Must-visit for rare Panama Gesha and Colombian anaerobic pour overs in Jimbocho.",
            name: "Glitch Coffee & Roasters",
            city: "Tokyo",
            neighborhood: "Jimbocho",
            countryCode: "JP",
            latitude: 35.6946,
            longitude: 139.7595,
            vibes: ["tiny", "experimental"],
            favoriteDrinks: ["single-origin pour over", "tasting flight"],
            createdAt: Date().addingTimeInterval(-3600 * 24 * 4)
        )

        // Starter Roasts + Recipes (tagged to their cafes & roasters)
        let b1 = Bean(
            name: "Worka Sakaro",
            originCountryCode: "ET",
            originRegion: "Gedeb",
            process: "Washed",
            altitude: "2,100m",
            farmer: "Worka Cooperative",
            roastLevel: "Light",
            variety: "Heirloom",
            tastingNotes: "White peach, bergamot, jasmine",
            brewMethod: "espresso",
            grindSize: "2.3",
            doseInGrams: 18.0,
            yieldGrams: 46.0,
            shotTimeSeconds: 30,
            preInfusionSeconds: 7,
            ratingTier: .goat,
            reviewExperienceAdj: "electric",
            reviewFlavor1: "sparkling bergamot",
            reviewFlavor2Sweetness: "candied white peach",
            reviewFlavor3: "silky jasmine",
            reviewOverallAdj: "effortlessly balanced",
            roaster: sey,
            taggedCafe: seyCafe,
            createdAt: Date().addingTimeInterval(-3600 * 24 * 1)
        )
        let b1Note = BrewNote(text: "Longer 7s pre-infusion unlocked crazy peach sweetness.", bean: b1)

        let b2 = Bean(
            name: "Finca El Paraíso",
            originCountryCode: "CO",
            originRegion: "Cauca",
            process: "Thermal Shock Washed",
            altitude: "1,950m",
            farmer: "Diego Bermúdez",
            roastLevel: "Light-Medium",
            variety: "Pink Bourbon",
            tastingNotes: "Guava, strawberry milk, lime zest",
            brewMethod: "pour over",
            grindSize: "5.2",
            doseInGrams: 15.0,
            yieldGrams: 250.0,
            shotTimeSeconds: 165,
            preInfusionSeconds: 40,
            ratingTier: .dope,
            reviewExperienceAdj: "juicy",
            reviewFlavor1: "ripe guava",
            reviewFlavor2Sweetness: "sweet strawberry",
            reviewFlavor3: "zesty lime",
            reviewOverallAdj: "wildly aromatic",
            roaster: dak,
            taggedCafe: dakCafe,
            createdAt: Date().addingTimeInterval(-3600 * 24 * 3)
        )

        let b3 = Bean(
            name: "Potrerillos",
            originCountryCode: "GT",
            originRegion: "Huehuetenango",
            process: "Washed",
            altitude: "1,750m",
            farmer: "Familia Morales",
            roastLevel: "Light",
            variety: "Caturra",
            tastingNotes: "Honeycrisp apple, milk chocolate, toasted almond",
            brewMethod: "espresso",
            grindSize: "2.6",
            doseInGrams: 18.5,
            yieldGrams: 40.0,
            shotTimeSeconds: 28,
            preInfusionSeconds: 5,
            ratingTier: .dope,
            reviewExperienceAdj: "cozy",
            reviewFlavor1: "crisp apple",
            reviewFlavor2Sweetness: "velvety milk chocolate",
            reviewFlavor3: "toasted almond",
            reviewOverallAdj: "crowd-pleasing",
            roaster: laCabra,
            taggedCafe: laCabraEV,
            createdAt: Date().addingTimeInterval(-3600 * 24 * 6)
        )

        let b4 = Bean(
            name: "Monarch Blend",
            originCountryCode: "BR",
            originRegion: "Sul de Minas",
            process: "Natural / Washed",
            altitude: "1,250m",
            farmer: "Partner Farms",
            roastLevel: "Medium-Dark",
            variety: "Bourbon & Typica",
            tastingNotes: "Dark chocolate, molasses, dried cherry",
            brewMethod: "espresso",
            grindSize: "2.9",
            doseInGrams: 19.0,
            yieldGrams: 38.0,
            shotTimeSeconds: 27,
            preInfusionSeconds: 4,
            ratingTier: .mid,
            reviewExperienceAdj: "classic",
            reviewFlavor1: "bittersweet cocoa",
            reviewFlavor2Sweetness: "warm molasses",
            reviewFlavor3: "subtle cherry",
            reviewOverallAdj: "great in oat milk",
            roaster: onyx,
            createdAt: Date().addingTimeInterval(-3600 * 24 * 10)
        )

        [sey, laCabra, onyx, dak].forEach { context.insert($0) }
        [seyCafe, laCabraEV, laCabraSoho, dakCafe, prolog, glitch].forEach { context.insert($0) }
        [b1, b2, b3, b4].forEach { context.insert($0) }
        context.insert(b1Note)
    }
}
