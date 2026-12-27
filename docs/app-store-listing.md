# App Store Connect Listing Copy — Roast Goat

Ready-to-paste fields for **App Store Connect** (`1.0`).

---

## App Information

- **App Name:** `Roast Goat`
- **Subtitle (max 30 chars):** `Tactile Coffee & Cafe Journal` *(29 chars)*
- **Bundle ID:** `com.lindseyreinhardsilva.RoastGoat`
- **Primary Category:** `Food & Drink`
- **Secondary Category (optional):** `Lifestyle`
- **Age Rating:** `4+` (All answers: None)
- **Price:** Free (or your chosen tier)

---

## Version 1.0 Copy

### Promotional Text *(editable anytime without an app update, max 170 chars)*
> Catalog every coffee bag, dial in your recipes, map your favorite cafes and uncharted spots, and share curated city or roaster guides—all private in your iCloud.

### Description
> **Roast Goat** is a tactile, stationery-inspired coffee journal built for cataloging the beans you brew and the cafes you love.
>
> **ROASTS + RECIPES**
> • Snap a photo of any coffee bag—Roast Goat reads the label on-device to pre-fill origin, region, roaster, process, variety, altitude, and tasting notes.
> • Dial in your brew recipe (dose, yield, shot time, grind size, pre-infusion, and expandable brewing notes).
> • Write playful fill-in-the-blank Mad Libs tasting reviews and stamp each roast on the five-tier scale: WOAT · NOPE · MID · DOPE · GOAT.
> • Filter and reshuffle your deck by origin, roaster, or rating.
>
> **CAFES & UNCHARTED SPOTS**
> • Search any cafe on Apple Maps to auto-fill city, neighborhood, coordinates, and quick directions.
> • Log shop vibes, favorite drinks, photos, multi-location links, and cafe Mad Libs reviews.
> • Keep a lightweight **Uncharted** wishlist of cafes you haven't visited yet—and upgrade any spot into a full Cafe card the moment you go.
>
> **ROASTER PROFILES & 3D COFFEE GLOBE**
> • Link roasts and cafes under shared Roaster Profiles with origin stories and locations.
> • Spin an interactive 3D globe pinned with every cafe, roaster, and uncharted spot you've logged.
>
> **SHARE CARDS & CURATED SUB-DECKS**
> • Share an individual tasting card or an entire curated guide—by city, origin country, coffee region, roaster, or your uncharted wishlist.
>
> **MAKE IT YOURS, KEEP IT PRIVATE**
> • Switch live between 10 handcrafted color palettes in Settings.
> • 100% private: stored on your iPhone and synced exclusively through your private Apple iCloud database. Zero accounts, zero ads, zero third-party tracking.

### Keywords *(max 100 chars, comma-separated, no spaces after commas)*
`coffee,espresso,journal,roaster,cafe,brew,recipe,pour over,tasting,beans,barista,coffee shop,tracker` *(100 chars)*

---

## URLs (Host via GitHub Pages in 2 Minutes)

1. Push this repo to GitHub (public repo, or a tiny public `roastgoat-site` repo with just `docs/`).
2. In GitHub → **Settings → Pages** → Source: **Deploy from a branch** → Branch: `main`, Folder: `/docs` → **Save**.
3. Wait ~60 seconds, then paste your live URLs into App Store Connect:
   - **Support URL:** `https://<your-github-username>.github.io/<repo-name>/`
   - **Privacy Policy URL:** `https://<your-github-username>.github.io/<repo-name>/privacy.html`

---

## App Privacy (Nutrition Label)

- **"Do you or your third-party partners collect data from this app?"** → **No, we do not collect data from this app.**
- Matches `RoastGoat/Resources/PrivacyInfo.xcprivacy` (private CloudKit databases unreadable by the developer are not considered data collection by Apple).

---

## Export Compliance

- Already declared in `Info.plist`: `ITSAppUsesNonExemptEncryption = NO`.
- If prompted in App Store Connect: uses only standard Apple iOS/iCloud encryption → **Exempt**.

---

## App Review Information (Notes for Reviewer)

> Roast Goat is a personal coffee journal with no login or external accounts required.
> To explore the app quickly with populated cards, open the `...` menu in the top right → **Settings** → tap **Add Sample Roasts & Cafes** to load 4 sample roasts, 4 cafes, and linked roasters.
> Bag photo OCR runs 100% on-device via Apple Vision when adding a photo to a new roast. All data stays locally on device and in the user's private iCloud database.

---

## Recommended iPhone Screenshots (6.9" Display)

Take these 5–6 screenshots directly on your iPhone (with Sample Data or your own best entries loaded):
1. **Roasts + Recipes Deck** — stacked cards with origin stamps & ratings.
2. **Roast Detail Card** — bag photo, recipe specs, and rendered Mad Libs review.
3. **Cafes Deck / Cafe Detail** — mini-map, city stamp, vibes, and favorite drinks.
4. **3D Coffee Globe** — rotating Natural Earth globe with 3D pushpins and selected pin sheet.
5. **Share Sub-Deck Preview** — e.g., *New York · City Coffee Guide* or *SEY Coffee · Roaster Guide*.
6. **Settings Palette Gallery** — showing the handcrafted color palettes.
