# Roast Goat — Architecture & Security Design

## 1. Platform & Stack

- **Target:** iPhone only, iOS 17.0+ (portrait-first).
- **UI:** SwiftUI with native transitions, spring physics, and haptics for the Apple Wallet–style card stack.
- **Persistence:** SwiftData backed by **CloudKit Private Database** (`iCloud.<bundle-id>`).
- **Maps:** Apple MapKit (`Map`, `MapCameraPosition`, `MKLocalSearch`) with deep links to Apple Maps and Google Maps for turn-by-turn routing.
- **Dependencies:** Zero third-party SDKs required for v1 (keeps attack surface, binary size, and App Store Privacy disclosures minimal).

---

## 2. Data Model (CloudKit-Compatible SwiftData)

> **Important CloudKit Design Rule:** SwiftData models synced with CloudKit must have **default values on all non-optional properties**, **optional relationships** (no `@Attribute(.unique)`), and **external storage** for image data (`@Attribute(.externalStorage)`). Designing for these rules from Day 1 prevents painful schema migrations later.

```mermaid
erDiagram
    ROASTER ||--o{ BEAN : roasts
    ROASTER ||--o{ CAFE : operates_or_supplies
    CAFE ||--o{ BEAN : tagged_shop
    CAFE }o--o{ CAFE : linked_locations
    BEAN ||--o{ BREW_NOTE : has_notes

    ROASTER {
        UUID id
        String name
        String location
        String story
        Bool hasCoffeeShop
        Data logoData
        Date createdAt
        Date updatedAt
    }

    BEAN {
        UUID id
        String name
        String originCountryCode
        String originRegion
        String process
        String altitude
        String farmer
        String roastLevel
        String variety
        String tastingNotes
        Data bagPhotoData
        String brewMethod
        String grindSize
        Double doseInGrams
        Double yieldGrams
        Double shotTimeSeconds
        Double preInfusionSeconds
        String ratingTier
        String reviewExperienceAdj
        String reviewFlavor1
        String reviewFlavor2Sweetness
        String reviewFlavor3
        String reviewOverallAdj
        Date createdAt
        Date updatedAt
    }

    BREW_NOTE {
        UUID id
        String text
        Date createdAt
    }

    CAFE {
        UUID id
        String name
        String city
        String neighborhood
        Double latitude
        Double longitude
        String websiteURL
        Data shopPhotoData
        Data logoData
        String[] vibes
        String[] favoriteDrinks
        String locationGroupID
        String ratingTier
        String reviewFeelingNoun
        String reviewAtmosphereAdj
        String reviewBaristaAdj1
        String reviewBaristaAdj2
        String reviewDrinkFreq
        String reviewDrinkAdj
        String reviewComeHereVerbPhrase
        Date createdAt
        Date updatedAt
    }
```

### Key Modeling Decisions
- **Multi-Location Cafes:** Sharing a `locationGroupID` (or linking cafes under the same `Roaster`/brand group) lets any cafe card show *"Other locations"* cleanly while remaining CloudKit-friendly.
- **Rating Enum (`RatingTier`):** Stored as raw `String` (`woat`, `nope`, `mid`, `dope`, `goat`) with ordered numeric rank (`1...5`) for sorting/filtering.
- **Country Flags:** Store ISO 3166-1 alpha-2 country code (e.g., `"ET"`, `"CO"`, `"BR"`) so the UI renders consistent Unicode country flags (`🇪🇹`, `🇨🇴`, `🇧🇷`) and sorts alphabetically by localized country name.
- **Image Sizing:** Downscale & compress bag/shop photos (e.g., max 1600px, JPEG quality ~0.8) before saving into `@Attribute(.externalStorage)` so iCloud sync stays fast and lightweight.

---

## 3. Screen & Navigation Map

```mermaid
flowchart TD
    Home["Home Screen\n[Globe] (Roasts + Recipes) (Cafes) (+) (...)"]
    Home --> Globe["3D Globe View\n(Apple MapKit)"]
    Home --> RRStack["Roasts + Recipes\nApple Wallet Card Stack"]
    Home --> CafeStack["Cafes\nApple Wallet Card Stack"]
    Home --> AddSheet["+ Log Something New\n(Bean / Cafe / Roaster)"]
    Home --> Menu["... Menu\n(Filters & Settings)"]

    RRStack --> RRDetail["Roast + Recipe Card\nPhoto, Info, Recipe, Mad Libs Review"]
    CafeStack --> CafeDetail["Cafe Card\nPhoto, Logo, Vibes, Drinks, Mini-Map, Mad Libs Review"]

    RRDetail --> RoasterProfile["Roaster Profile\nLocation, Story, Linked Beans & Cafes"]
    CafeDetail --> RoasterProfile
    CafeDetail --> Routing["Route to Shop\n(Apple Maps / Google Maps)"]
    CafeDetail --> OtherLoc["Linked Cafe Locations"]
    Globe --> CafeDetail
```

---

## 4. Security & Privacy Architecture

Because Roast Goat is a personal journal synced via iCloud, security is designed into the architecture from the start:

1. **Private CloudKit Database Only**
   - All records live in the user's **Private CloudKit database** (`CKDatabase.Scope.private`), scoped strictly to their signed-in Apple ID.
   - Neither the developer nor any other user can read or query the user's records.
   - Data is encrypted in transit (TLS) and at rest by Apple, and automatically benefits from **Advanced Data Protection for iCloud** (end-to-end encryption) when enabled on the user's Apple account.
2. **On-Device Data Protection**
   - Enable the **`Data Protection` (`NSFileProtectionComplete`)** entitlement so the local SwiftData SQLite store and cached photos are hardware-encrypted whenever the iPhone is locked.
   - Optional future enhancement: Face ID / Touch ID app lock toggle in Settings using `LocalAuthentication`.
3. **Zero Third-Party Tracking or External Backends**
   - No custom server, no analytics SDKs, no crash-reporting SDKs sending user content, and no hardcoded API keys in the app binary.
   - Include Apple's required **`PrivacyInfo.xcprivacy`** privacy manifest declaring zero tracking and no collected user data.
4. **Least-Privilege iOS Permissions**
   - **Photos:** Use SwiftUI's out-of-process **`PhotosPicker`** (zero full photo-library read permission required).
   - **Camera:** Request `NSCameraUsageDescription` only if/when the user chooses to take a new photo directly.
   - **Location:** Request `NSLocationWhenInUseUsageDescription` only when needed (e.g., centering the map or finding a nearby shop); never request "Always" location access.
5. **Safe Auto-Logo Fetching**
   - Enforce **HTTPS-only** (`App Transport Security` enabled, no arbitrary HTTP exceptions).
   - Fetch only static image/favicon assets with strict byte-size limits (e.g., ≤ 512 KB), short timeouts, and image-format validation (`UIImage(data:)`), never executing remote HTML/JS.
   - Provide a toggle in **Settings** to disable automatic logo lookups if desired.
6. **Clean Repository Hygiene**
   - Never commit signing certificates (`.p12`), provisioning profiles, or local `.xcconfig` overrides (enforced in `.gitignore`).
