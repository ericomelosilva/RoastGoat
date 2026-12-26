# App Store & Apple Developer Program Checklist

Step-by-step roadmap to take **Roast Goat** from local Xcode builds to the iOS App Store using the **$99/year Apple Developer Program**.

---

## 1. Apple Developer Program Setup ($99/year)

- [ ] Enroll in the [Apple Developer Program](https://developer.apple.com/programs/) (Individual account, $99/year) using your Apple ID with two-factor authentication enabled.
- [ ] Choose a permanent **Bundle Identifier** (reverse-DNS format, e.g., `com.<your-domain-or-handle>.RoastGoat`). *Cannot be changed after App Store creation.*
- [ ] In **Certificates, Identifiers & Profiles** (or automatically via Xcode Signing & Capabilities):
  - [ ] Register the App ID with **iCloud (CloudKit)** and **Data Protection** capabilities enabled.
  - [ ] Create the CloudKit Container (`iCloud.<bundle-id>`).
- [ ] Sign into Xcode with your Apple Developer account (`Xcode → Settings → Accounts`).

---

## 2. iCloud / CloudKit Deployment Hygiene

- [ ] Test sync across two devices (or Simulator + physical iPhone) in the **CloudKit Development** environment.
- [ ] Before releasing to TestFlight/App Store, open **CloudKit Console** and **Deploy Schema Changes to Production** (SwiftData + CloudKit requires the production schema to be deployed before external/production builds sync properly).
- [ ] Verify behavior when the user is signed out of iCloud (app should still work cleanly offline/locally and show a non-intrusive status in Settings).

---

## 3. TestFlight (Early Daily iPhone Use)

- [ ] Create the **Roast Goat** app record in **App Store Connect**.
- [ ] Archive a build in Xcode (`Product → Archive`) and upload to App Store Connect.
- [ ] Add yourself to an **Internal Testing** group in TestFlight (no Beta App Review required; ready within minutes of upload).
- [ ] Dogfood the app daily on iPhone while iterating through Phases 2–5.

---

## 4. App Store Submission Readiness

### Assets & Metadata
- [ ] **App Icon:** 1024×1024 PNG (no alpha/transparency) + Dark/Tinted variants for iOS 18+.
- [ ] **Launch Screen:** Clean, fast native SwiftUI launch screen matching the app palette.
- [ ] **Screenshots:** iPhone 6.9" (and 6.5"/6.7" as required by App Store Connect) showing Wallet card stacks, a Roast + Recipe card, a Cafe card with Mad Libs review, and the 3D Globe View.
- [ ] **App Store Copy:** Name (`Roast Goat`), Subtitle, Description, Keywords, Category (`Food & Drink`).

### Privacy & Compliance
- [ ] **`PrivacyInfo.xcprivacy`:** Included in app bundle (zero tracking, zero third-party data sharing).
- [ ] **`Info.plist` Usage Descriptions:**
  - `NSCameraUsageDescription` — *"Take photos of coffee bags and cafes for your Roast Goat journal."*
  - `NSLocationWhenInUseUsageDescription` — *"Find nearby coffee shops and show your position on the map."*
- [ ] **Privacy Policy URL:** Publish a simple, transparent Privacy Policy page (can be hosted free via GitHub Pages from this repo) stating that all journal data stays on-device and in the user's private iCloud account.
- [ ] **App Store Privacy Nutrition Label:** Mark *"Data Not Collected"* (Apple does not treat private CloudKit data unreadable by the developer as "collected").
- [ ] **Export Compliance:** Answer encryption declaration in App Store Connect (standard iOS HTTPS/iCloud encryption qualifies as exempt — set `ITSAppUsesNonExemptEncryption = NO` in `Info.plist`).
- [ ] **Auto-Logo Review Safety:** Ensure cafes work gracefully without external logos and that any auto-fetched brand mark is strictly user-initiated/cached for personal cataloging (avoid bundling third-party trademarked logos directly inside the app binary).

---

## 5. Release

- [ ] Final regression test on physical iPhone (fresh install + iCloud restore).
- [ ] Submit build for **App Store Review**.
- [ ] Release!
