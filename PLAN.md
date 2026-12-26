# Roast Goat — iOS App Plan

> Extracted from handwritten concept notes (*"Lindsey's Coffee App — Christmas 2026"*) and confirmed for iPhone-only native development.

---

## 1. Vision & Confirmed Decisions

**Roast Goat** is a personal iPhone app for cataloging coffee beans, dialing in brew recipes, profiling roasters, and tracking favorite coffee shops by city.

- **App Name:** **Roast Goat**
- **Target Platform:** **iPhone only (iOS 17+)** — native **SwiftUI + SwiftData**.
- **Distribution:** **Apple Developer Program ($99/year)** → TestFlight → App Store.
- **Scope & Sync:** **Personal coffee journal** with **private iCloud sync (CloudKit)** so data stays seamlessly synced across personal Apple devices.
- **Security & Privacy:** Private Apple ID–scoped storage, hardware-backed device encryption, zero third-party analytics/backends, and least-privilege iOS permissions.
- **Maps & Globe:** Native **Apple MapKit** (3D Globe View + embedded cafe mini-maps) with one-tap routing to Apple Maps or Google Maps.
- **Visual Direction:** Inspired by **Apple Wallet** as a tactile card-deck metaphor — entries live as stacked cards that fan/expand when tapped, with a **deck reshuffle animation** when filters change.
- **Sharing:** Native on-device **Share Card** image export in v1 (zero-backend, private); optional real Apple Wallet pass (`.pkpass` via a Pass Type ID signing service) as a post-v1 enhancement.
- **Signature Twist:** Structured **Mad Libs–style reviews** paired with a custom 5-tier rating scale (**WOAT → NOPE → MID → DOPE → GOAT**).

---

## 2. Information Architecture & Navigation

### Top Navigation Bar (Home Screen)
| Control | Function |
|---|---|
| **Globe View icon** *(far left)* | Interactive 3D Apple MapKit globe showing logged cafes (and optionally bean origins) worldwide. |
| **`Roasts + Recipes`** *(pill tab)* | Apple Wallet–style card stack of logged coffee bags & recipes. Card header: `BEAN NAME — ROASTER [icon/flag]`. |
| **`Cafes`** *(pill tab)* | Apple Wallet–style card stack of logged coffee shops. Card header: `CAFE NAME — CITY [icon/logo]`. |
| **`+`** *(button)* | Log something new (new Roast + Recipe, Cafe, or Roaster). |
| **`...`** *(menu button)* | **Settings** and **Filters**. |

### Filtering System
- **Dropdown from Filter:**
  - Alphabetical list with **country flags** (for origins/locations).
  - **Stackable filters** (combine multiple criteria at once).
- **Filter Dimensions:**
  - **Roasts + Recipes (`R+R`):** Origin *(and Region)*, Roaster *(plus optional rating/process filters)*.
  - **Cafes:** City, Vibe *(plus multi-location / roaster links)*.

---

## 3. Core Entities & Features

### 3.1 Roasts + Recipes (Bean & Brew Tracking)
Catalog coffee bags with photos, origin metadata, brew recipes, and a Mad Libs review.

**Card / Entry Layout (`Roasts + Recipes`):**
1. **Photo of Bag** — camera capture or privacy-preserving photo picker (`PhotosPicker`).
2. **INFO**
   - Name
   - Roaster *(links to Roaster Profile)*
   - Origin — Region *(with country flag)*
   - Process *(e.g., Washed, Natural, Honey)*
   - Altitude
   - Farmer / Producer
   - *Optional metadata from notes:* Roast level, Variety, Tasting notes, Tag to coffee shop *(where purchased/tasted)*. *(Note: "Date of roast" was intentionally omitted.)*
3. **RECIPE (Brew Process)**
   - Brew Method *(e.g., Espresso, Pour Over, AeroPress)*
   - Grind Size
   - Dose In (g)
   - Yield (g)
   - Shot / Extraction Time (s)
   - Pre-Infusion Time (s)
   - Notes re: Brewing `(+)` *(expandable / multi-entry brew notes)*
4. **REVIEW (Mad Libs Template)**
   > "With this bag of beans, you will have a(n) **[adj (+ or −)]** drinking experience!
   > The flavors are **[adj w/ tasting note]**, **[adj ref sweetness / tasting note]**, and **[adj w/ tasting note]**.
   > If you're searching for a(n) **[brew method]** that is **[adj describing overall impression]**, look no further!
   > This was a **[WOAT | NOPE | MID | DOPE | GOAT]** coffee."

---

### 3.2 Cafes (Coffee Shop Tracker by City)
Track coffee shops visited across cities with vibe tags, favorite drinks, map routing, and a Mad Libs review.

**Card / Entry Layout (`Cafe`):**
1. **Shop Photo** — camera capture or `PhotosPicker` upload.
2. **Auto-Embedded Logo** — fetch/embed shop logo over HTTPS when available (opt-in/safe fetch), with manual fallback or monogram badge.
3. **Details**
   - Name
   - City — Neighborhood
   - Roaster *(links to Roaster Profile)*
   - Vibe `(+)` — expandable tags covering style (`sit-in` / `take-away`) and size (`hang out` / `tiny`), plus custom tags.
   - Favorite Drink(s) `(+)` — expandable drink tracker (e.g., oat cappuccino, specialty drinks).
4. **Map View**
   - Embedded native Apple MapKit preview; **tap to route to shop** (opens Apple Maps or Google Maps if installed).
5. **Multi-Location Metadata**
   - Link to other locations of the same cafe/brand.
6. **REVIEW (Mad Libs Template)**
   > "Walking into **[cafe]**, you feel a sense of **[noun for feeling]**.
   > The atmosphere is **[adj]**.
   > Baristas are **[adj]** and **[adj]**.
   > Drinks are **[frequency word]** **[adj]**.
   > Come here to **[verb phrase]**.
   > This cafe is a **[WOAT | NOPE | MID | DOPE | GOAT]** spot!"

---

### 3.3 Roaster Profiles
Shared entity linking both **Roasts + Recipes** and **Cafes**.
- Name & Logo
- Location
- Story / Notes
- Coffee shop? (`yay` or `nay` — links to their Cafe card(s) if yes)
- Automatically surfaces all beans roasted by them and cafes serving them.

---

### 3.4 Rating Scale
Unified 5-tier scale used across both Roasts + Recipes and Cafes:

| Tier | Label | Meaning |
|---|---|---|
| 1 | **WOAT** | Worst of All Time |
| 2 | **NOPE** | Would not revisit / rebuy |
| 3 | **MID** | Average / forgettable |
| 4 | **DOPE** | Great, would gladly return/rebuy |
| 5 | **GOAT** | Greatest of All Time |

---

## 4. Technical, Sync & Security Architecture

| Layer | Choice | Details |
|---|---|---|
| **UI Framework** | **SwiftUI** (iOS 17+, iPhone portrait-first) | Native Apple Wallet–style stacked card deck, smooth springs/haptics, zero external UI dependencies. |
| **Persistence & Sync** | **SwiftData + CloudKit Private Database** | Offline-first local store backed by the user's private iCloud container. Automatic conflict resolution & sync across devices signed into the same Apple ID. |
| **Security & Privacy** | **Zero-backend, Apple-native encryption** | Data stays strictly in the user's private iCloud DB (never visible to developers or other users), encrypted in transit (TLS) and at rest (supports Apple Advanced Data Protection). Device-level `NSFileProtectionComplete`. No third-party SDKs, trackers, or API keys shipped in the binary. |
| **Maps & Globe** | **Apple MapKit** (`Map` + `MKLocalSearch`) | Free native 3D Globe View and embedded shop maps with no API keys or cloud billing. Deep-link routing to Apple Maps and Google Maps. |
| **Photos & Media** | `PhotosPicker` + camera + SwiftData `@Attribute(.externalStorage)` | Out-of-process `PhotosPicker` avoids requesting broad photo-library read access; compressed images sync cleanly via CloudKit `CKAsset`. |
| **Auto-Logos** | HTTPS-only metadata/favicon fetch with strict size & MIME validation | Optional/graceful fallback to monogram badge; no unverified web content executed. |

See [docs/architecture.md](docs/architecture.md) for the full data model, CloudKit constraints, and security design.

---

## 5. App Store & Apple Developer Program ($99/yr) Roadmap

See [docs/app-store-checklist.md](docs/app-store-checklist.md) for the step-by-step checklist covering:
1. Apple Developer Program enrollment ($99/yr), Bundle ID, and iCloud CloudKit container setup.
2. Early daily testing on iPhone via **TestFlight**.
3. Privacy Policy (zero data collected), `Info.plist` permission strings, App Icon, screenshots, and App Store Connect submission.

---

## 6. Phased Delivery Plan

- **Phase 0 — Repo Stub & Design Alignment (Current)**
  - Finalize docs, architecture, security posture, App Store checklist, `.gitignore`, and directory layout before writing code.
- **Phase 1 — Xcode Project Setup & Core Data Layer**
  - Create iPhone-only SwiftUI + SwiftData Xcode project configured for iCloud Private CloudKit sync and Data Protection.
- **Phase 2 — MVP Core (`Roasts + Recipes` + Reshuffling Card Deck)**
  - Home top bar (`Globe`, `Roasts + Recipes`, `Cafes`, `+`, `...`), Apple Wallet–inspired stacked card deck with filter reshuffle animation, `Roasts + Recipes` create/view/edit flow, bag photos, recipe tracking, Mad Libs review builder, `WOAT–GOAT` rating, stackable filters with country flags, and on-device **Share Card** image export.
- **Phase 3 — `Cafes` & `Roaster Profiles`**
  - `Cafes` card stack & detail screen, vibe & drink tags, multi-location linking, Roaster Profiles, and Cafe filters (city, vibe).
- **Phase 4 — 3D Globe View, Map Routing & Auto-Logos**
  - Interactive MapKit 3D Globe View, embedded cafe mini-map + Apple/Google Maps routing, safe auto-logo lookup.
- **Phase 5 — Polish, Security Audit & App Store Release**
  - Animations/haptics, CloudKit sync verification across devices, App Icon, Privacy Policy, TestFlight beta, App Store submission *(plus optional v1.1 `.pkpass` Apple Wallet pass export via Pass Type ID signing service)*.
