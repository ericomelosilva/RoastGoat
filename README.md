# Roast Goat

A personal iPhone app for tracking coffee beans, dialing in brew recipes, profiling roasters, and cataloging favorite coffee shops by city — styled after **Apple Wallet** with **Mad Libs** reviews and a **WOAT → GOAT** rating scale.

## Status

**Phase 4 — Interactive 3D Rotating Globe View & Metadata Geocoding Complete** *(ready for Phase 5: Polish & App Store Release)*

## Documentation

- [PLAN.md](PLAN.md) — Product vision, features, Mad Libs templates, and phased delivery roadmap.
- [docs/architecture.md](docs/architecture.md) — Native SwiftUI + SwiftData + Private CloudKit architecture, data models, navigation map, and security design.
- [docs/app-store-checklist.md](docs/app-store-checklist.md) — Apple Developer Program ($99/yr), iCloud setup, TestFlight, and App Store release checklist.

## Tech Stack (Planned)

- **Platform:** iPhone (iOS 17+)
- **UI:** SwiftUI (Apple Wallet–inspired stacked cards)
- **Storage & Sync:** SwiftData + iCloud CloudKit Private Database
- **Maps & Globe:** Apple MapKit (3D Globe View + mini-maps + Apple/Google Maps routing)

## Repository Layout

```text
RoastGoat/
├── PLAN.md                     # Product & delivery plan
├── README.md                   # Project overview
├── docs/
│   ├── architecture.md         # Data models, CloudKit & security architecture
│   └── app-store-checklist.md  # Apple Developer Program & App Store checklist
└── RoastGoat/                  # Planned iOS app source structure (stubbed)
    ├── App/                    # App entry point, ModelContainer, configuration
    ├── Models/                 # SwiftData models (Bean, BrewRecipe, Cafe, Roaster)
    ├── Views/
    │   ├── Home/               # Top pill bar, Apple Wallet card stacks, filters
    │   ├── RoastsAndRecipes/   # Bean & brew detail/editor screens
    │   ├── Cafes/              # Cafe detail/editor screens & mini-map
    │   ├── Roasters/           # Roaster profile screens
    │   └── Globe/              # 3D Apple MapKit Globe View
    ├── Components/             # Shared UI (WalletCard, MadLibsReview, RatingPicker)
    ├── Services/               # MapKit routing, safe logo fetcher, country flags
    └── Resources/              # Assets, app icon, privacy manifest
```
