# TERRACE — App Store Connect Launch & 2027 Compliance Kit

Everything required to submit **TERRACE** (`v1.0.0`, build `1`, codebase `v36`) to the Apple App Store for iPhone and iPad in **2027** — including ASO-optimized store copy, the updated 2027 Age Rating & California AB 1043 compliance answers, App Privacy nutrition label, EU DSA guidance, and Xcode 26/27 submission steps.

---

## 1. Favorable App Store Name, Subtitle & Store Copy (Copy-Paste Ready)

All limits are verified against Apple's App Store Connect constraints (Name ≤ 30 chars, Subtitle ≤ 30 chars, Promotional Text ≤ 170 chars, Keywords ≤ 100 bytes, Description ≤ 4,000 chars).

### App Store Listing Name (30-char limit)
- **Primary Recommended (22 chars):** `Terrace: Tower Stacker`
  - *Why it wins:* Distinct from existing App Store titles (`Tiny Terraces`, `Terrace Tray`, `Terrace: Puzzle & Decorate`, `Terrace Fight`), puts the highest-intent search terms (`Tower`, `Stacker`) directly in the Title, and pairs cleanly with the short home-screen icon name `TERRACE` (`CFBundleDisplayName` in `Terrace/Info.plist`).
- **Alternate Option A — Poetic (23 chars):** `Terrace: Sunstone Stack`
- **Alternate Option B — Architectural (24 chars):** `Terrace: Courtyard Stack`

### Subtitle (30-char limit)
```text
Cozy Daily & 25s Rush Puzzle
```
*(28 chars — zero duplicate words with the Title; indexes `Cozy`, `Daily`, `Rush`, `Puzzle`.)*

### Promotional Text (170-char limit, editable anytime without a new build)
```text
Stack sun-warmed stone towers with one thumb. Play today's shared Daily Tower, chase 25-second Solar Fever in Rush 25, or unwind in no-fail Zen. Zero ads, 100% offline.
```
*(168 chars)*

### Keywords Field (100-byte limit — comma-separated, no spaces, zero duplicates with Name/Subtitle/Categories)
```text
block,stacking,zen,relaxing,offline,thumb,architect,mediterranean,courtyard,balcony,timing,calm,iso
```
*(99 bytes — intentionally omits `terrace`, `tower`, `stacker`, `cozy`, `daily`, `rush`, `puzzle`, `arcade`, `game`, and `games` because Apple already indexes those from your Name, Subtitle, and Categories.)*

### Categories
- **Primary Category:** `Games` → `Arcade`
- **Secondary Category:** `Games` → `Puzzle`

### Full App Store Description (under 4,000 chars)
```text
Build sun-drenched Mediterranean towers one satisfying tap at a time.

TERRACE is a tactile architectural stacker crafted for one-thumb play on iPhone and iPad. Drop warm travertine slabs into alignment, cantilever leafy courtyard balconies to earn extra breathing room, and crown every tenth story with a Gilded Keystone.

FOUR WAYS TO BUILD
• Monument — Endless vertical climb with crisp stone physics, Floor-3 Sun-Span arches, Double-Loggia ledges, and Horizon Ribbons marking your best runs in the sky.
• Rush 25 — A frantic 25-second score sprint. Chain first-pass Perfects to ignite ×3 Frenzy, strike Coral Fiesta and Freeze targets for ×4 / ×8 Solar Fever, and nail a last-second Final Bell buzzer beater.
• Daily Tower — One shared tower worldwide every day (00:00 UTC). Chase Clay, Olive, Gilded, and Cypress Laurels, build a streak, and earn a 1-day Siesta Grace shield when you reach Olive Laurel.
• Calm Flow Zen & Pure Precision — Toggle no-fail Zen inside Courtyard Folio for a quiet, unhurried build, or switch on Pure Precision for classic high-stakes stacking with no arches.

COLLECT, CUSTOMIZE & SHARE
• Courtyard Folio — Unlock 5 architectural stone palettes (Santorini Cobalt, Provence Lavender, Kyoto Cedar, Cinque Terre Citrus, Marrakech Riad) through gameplay milestones—no paywalls, no loot boxes.
• 7-Day Skyline Keepsake — Your recent towers linger softly along the courtyard horizon.
• Monument Postcards — Export crisp 9:16 story postcards of your tower or copy a 5-row vertical silhouette challenge link to dare friends to beat your height.

CRAFTED FOR iPHONE & iPAD
• Silky 120Hz ProMotion animation and bespoke Core Haptics envelopes for every stone thud, shear, balcony bloom, and keystone chime.
• Procedural courtyard acoustic synthesizer that respects your silent switch and lets your own music or podcasts keep playing.
• Optional iCloud progress sync across your Apple devices and Game Center leaderboards for Monument, Daily, Rush 25, and Pure.
• Full VoiceOver, Reduce Motion, and high-contrast Icon Cue support.

NO ADS. NO POPUPS. 100% OFFLINE.
TERRACE asks for no account, shows zero ads, includes zero third-party analytics or tracking SDKs, and plays anywhere—on a flight, on the train, or in a quiet five-minute break.
```

### What's New in Version 1.0 (for launch / first update)
```text
Welcome to TERRACE! Build sun-washed Mediterranean monuments across Monument, Rush 25, Daily Tower, and Calm Flow Zen—100% offline with 120Hz ProMotion, Core Haptics, Courtyard Folio stone unlocks, and 9:16 Monument Postcards.
```

### URLs & Support Contact
- **Privacy Policy URL (Live on GitHub Pages):** `https://tafokints.github.io/terrace/privacy.html` *(source: `terrace-pwa/privacy.html`; or use your custom domain if configured)*
- **Support URL (Live on GitHub Pages):** `https://tafokints.github.io/terrace/support.html` *(source: `terrace-pwa/support.html`)*
- **Marketing URL (optional):** `https://tafokints.github.io/terrace/`
- **Copyright:** `© 2027 <Your Name or Studio LLC>` *(replace before submitting)*

---

## 2. 2027 Kids Policy, Age Rating & Regional Age Assurance Compliance

### A. App Store Connect Age Rating Questionnaire (Updated Nov 2026 / Due Jan 12, 2027)
Complete **App Information → Age Rating → Edit**:
- All content frequency rows (Violence, Horror, Mature/Suggestive, Gambling, Drugs/Alcohol, Medical/Treatment, etc.): **None**
- **Shared Location** *(new mandatory 2026/2027 question)*: **No**
- **Dating and Relationships** *(new mandatory 2026/2027 question)*: **No**
- **Social Media Capabilities**: **No**
- **User-Generated Content**: **No**
- **Messaging and Chat**: **No**
- **Unrestricted Web Access**: **No**
- **Gambling / Loot Boxes / Contests**: **No**
- **Advertising**: **No**
- **In-App Controls (Parental Controls / Age Assurance)**: **No** *(no age-gated content or in-app purchases)*
- **Resulting Age Rating:** **`4+`**
- **Made for Kids (Kids Category):** **Leave UNCHECKED.** TERRACE is a general-audience **4+** game. Do not opt into the Kids Category unless you intend to place parental gates behind ShareLink, Privacy/Support links, and Game Center.

### B. 2027 Regional Age Assurance Laws (California AB 1043, Texas SB 2420, Brazil ECA Digital, etc.)
- **Implemented in Code:** `Terrace/Services/AgeAssuranceManager.swift` integrates Apple's `DeclaredAgeRange` framework (`#if canImport(DeclaredAgeRange)`, runtime-gated to `@available(iOS 26.2, *)`) and `Terrace/Terrace.entitlements` includes `<key>com.apple.developer.declared-age-range</key><true/>`.
- **How It Works:**
  1. On launch / foreground activation (never interrupting an active run or open Folio), `AgeAssuranceManager.shared.checkComplianceIfNeeded()` checks `try await AgeRangeService.shared.isEligibleForAgeFeatures`.
  2. Outside regulated jurisdictions, `isEligibleForAgeFeatures` returns `false` and the player sees **zero prompts**.
  3. Inside regulated jurisdictions (California from Jan 1, 2027 on iOS 27.3+; Texas; Brazil; and future regions added by Apple), it requests the statutory brackets (`ageGates: 13, 16, 18` → `<13`, `13–15`, `16–17`, `18+`).
  4. Returned brackets stay strictly in memory for the current session, are **never** written to disk/iCloud, **never** transmitted to any server, **never** used for ads/analytics, and **never** block 4+ gameplay if the user declines or uses an older OS/account.
- **Required Apple Developer Portal Step:** Enable the self-serve **Declared Age Range** capability on your App ID (`Identifiers → io.github.tafokints.terrace → Capabilities → Declared Age Range`) or in Xcode (`Signing & Capabilities → + Capability → Declared Age Range`).
- **Sandbox QA on iPhone (iOS 26.2+ / 27.3+):** Go to `Settings → Developer → Sandbox Apple Account → Manage → Age Assurance` to test `13–15`, `16–17`, `18+`, and `Declined` flows on a physical device (Simulator is unsupported by Apple for `DeclaredAgeRange`).
- **Future Updates (`PermissionKit`):** If a future version adds accounts, ads, chat, or raises the age rating, check `AgeRangeService.shared.requiredRegulatoryFeatures` and present a `SignificantAppUpdateTopic` via `PermissionKit`.
- *(Disclaimer: This technical implementation and documentation are engineering tools, not formal legal advice. Consult qualified counsel if you want a formal jurisdictional compliance review.)*

---

## 3. App Privacy ("Nutrition Label"), Privacy Manifest & Export Compliance

- **App Store Connect → App Privacy:**
  - *"Do you or your third-party partners collect data from this app?"* → **No, we do not collect data from this app** → displays **"Data Not Collected"**.
  - *Why accurate:* TERRACE has zero third-party SDKs, zero developer servers, zero analytics, and zero ads. Local `UserDefaults`, private Apple iCloud Key-Value Storage (`NSUbiquitousKeyValueStore`), and Apple-managed Game Center leaderboards (without developer server reads) are Apple first-party services.
- **Privacy Manifest (`Terrace/PrivacyInfo.xcprivacy`):** Already bundled and declares:
  - `NSPrivacyTracking = false`
  - `NSPrivacyCollectedDataTypes = []`
  - `NSPrivacyAccessedAPITypes`: `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1` (app-local preferences & scores).
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` is already set in `Terrace/Info.plist` (line 38–39), so App Store Connect will not ask the encryption questionnaire on upload.

---

## 4. EU Digital Services Act (DSA) Trader Status

Before publishing in any of the 27 EU storefronts, declare your status in **App Store Connect → Business → Compliance**:
- **Launching Free (no IAP, no ads, hobby/non-commercial release):** Declare **Non-Trader** — your personal street address and phone number are **not** published on the App Store.
- **Launching Paid, with In-App Purchases, or with Ads:** You are generally a **Trader** under EU DSA Articles 30–31 — Apple will verify and publicly display your business address, phone number, and email on EU product pages (use a registered business/virtual mailbox address rather than a home address).

---

## 5. Xcode 26 / Xcode 27 Build, Signing & App Store Connect Checklist

1. **SDK Minimums:**
   - **Now – March 2027:** Build & archive with **Xcode 26.2+** (iOS 26.2+ SDK) so `DeclaredAgeRange` compiles in.
   - **Starting April 2027:** Apple requires **Xcode 27+** (iOS 27 SDK; Xcode 27.3+ recommended for full California AB 1043 automatic sharing).
2. **Generate Xcode Project on Mac:**
   ```bash
   cd terrace-ios
   xcodegen generate
   open Terrace.xcodeproj
   ```
3. **Signing & Capabilities (`Terrace` target):**
   - Select your Apple Developer Team and verify `PRODUCT_BUNDLE_IDENTIFIER` (`io.github.tafokints.terrace`, or customize consistently across `project.yml`, `Info.plist`, `GameModels.swift`, and `apple-app-site-association`).
   - Confirm all 4 capabilities are active on your App ID & provisioning profile:
     1. **Game Center**
     2. **iCloud (Key-Value Storage)**
     3. **Associated Domains** (`applinks:tafokints.github.io`)
     4. **Declared Age Range** (`com.apple.developer.declared-age-range`)
4. **Host Web Companion Files (`terrace-pwa/`):**
   - Replace `TEAMID` in `terrace-pwa/.well-known/apple-app-site-association` with your 10-character Apple Developer Team ID and serve it over HTTPS with `Content-Type: application/json` (no redirects).
   - Host `terrace-pwa/privacy.html` and `terrace-pwa/support.html` over HTTPS (and update `support@terracegame.app` if using your own domain).
5. **Create 4 Game Center Classic Leaderboards (Higher is Better) in App Store Connect → Services → Game Center:**
   - `io.github.tafokints.terrace.lb.monument` — *Monument*
   - `io.github.tafokints.terrace.lb.daily` — *Daily Tower*
   - `io.github.tafokints.terrace.lb.rush` — *Rush 25*
   - `io.github.tafokints.terrace.lb.pure` — *Pure Precision*
   *(Calm Flow Zen is intentionally unranked.)*
6. **Capture Required Storefront Screenshots (Real Device or Simulator):**
   - **iPhone 6.9" Display** (`1320×2868` or `1290×2796`) — mandatory
   - **iPad 13" Display** (`2064×2752` or `2048×2732`) — mandatory (universal iPad support)
   - Recommended 5-shot sequence:
     1. *Title & Courtyard Monument* — "One-Thumb Architectural Stacking"
     2. *Rush 25 Solar Fever Mid-Run* — "25-Second Solar Fever & Final Bell"
     3. *Floor-3 Sun-Span Arch & Balcony* — "Cantilever Balconies & Keystones"
     4. *Courtyard Folio Palettes* — "Unlock 6 Mediterranean Stone Styles"
     5. *9:16 Monument Postcard* — "Share Postcards & Daily Rivals — Zero Ads"
7. **App Review Notes (Copy-Paste into App Store Connect → App Review Information):**
   ```text
   TERRACE is a 100% offline architectural stacking game requiring no account or login.

   Quick Review Guide:
   • Tap anywhere (or press Start) to drop moving stone slabs. Align within the tolerance window for Perfects, extend overhangs for Courtyard Balconies, and reach every 10th story for a widening Gilded Keystone.
   • Switch between Monument, Daily Tower, and Rush 25 on the title dock.
   • Tap the book icon (top-right) to open Courtyard Folio, where you can preview/equip stone palettes, toggle Calm Flow Zen (no-fail) or Pure Precision, toggle iCloud Progress Sync, read the Field Guide, or reset local data.
   • Photo Library write-only permission is requested only if the player taps Postcard → Save Image after a run.
   • Declared Age Range is requested only when `AgeRangeService.shared.isEligibleForAgeFeatures` is true in regulated jurisdictions; age signals are never persisted or transmitted off-device and never gate 4+ gameplay.
   ```
