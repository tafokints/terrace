# TERRACE — App Store Connect Launch & 2027 Compliance Kit

Everything required to submit **TERRACE** (`v1.0.0`, build `1`, codebase `v36`) to the Apple App Store for iPhone and iPad in **2027** — including ASO-optimized store copy, the updated 2027 Age Rating & California AB 1043 compliance answers, App Privacy nutrition label, EU DSA guidance, and Xcode 26/27 submission steps.

---

## 1. Recommended App Store Name, Subtitle & Store Copy (Copy-Paste Ready)

All limits are verified against Apple's App Store Connect constraints (Name ≤ 30 chars, Subtitle ≤ 30 chars, Promotional Text ≤ 170 chars, Keywords ≤ 100 bytes, Description ≤ 4,000 chars).

### App Store Listing Name (30-char limit)
- **Primary Recommended (22 chars):** `Terrace: Tower Stacker`
  - *Why it wins:* Distinct from existing App Store titles (`Tiny Terraces`, `Terrace Tray`, `Terrace: Puzzle & Decorate`, `Terrace Fight`), puts the highest-intent search terms (`Tower`, `Stacker`) directly in the Title, and pairs cleanly with the short home-screen icon name `TERRACE` (`CFBundleDisplayName` in `Terrace/Info.plist`).
- **Alternate Option A — Poetic (23 chars):** `Terrace: Sunstone Stack`
- **Alternate Option B — Architectural (24 chars):** `Terrace: Courtyard Stack`

### Subtitle (30-char limit)
```text
Cozy One-Tap Block Drop
```
*(23 chars — zero duplicate words with the Title or Categories; indexes `Cozy`, `One-Tap`, `Block`, `Drop`.)*

### Promotional Text (170-char limit, editable anytime without a new build)
```text
Stack sunlit stone with one thumb. Play today's shared Daily Tower, beat the 25-second Rush clock, or unwind in no-fail Calm Zen. Zero ads, 100% offline.
```
*(153 chars)*

### Keywords Field (100-byte limit — comma-separated, no spaces, zero duplicates with Name/Subtitle/Categories)
```text
stack,puzzle,builder,daily,zen,relaxing,offline,isometric,minimal,timing,reflex,endless,balance,sky
```
*(99 bytes — intentionally omits `terrace`, `tower`, `stacker`, `cozy`, `one`, `tap`, `block`, `drop`, `arcade`, `casual`, `game`, and `games` because Apple already indexes those from your Name, Subtitle, and Categories. Unlocks `block puzzle`, `tower builder`, `balance tower`, `sky stack`, `daily puzzle`, and `offline puzzle`.)*

### Categories
- **Primary Category:** `Games` → `Arcade`
- **Secondary Category:** `Games` → `Casual`

### Full App Store Description (under 4,000 chars)
```text
Drop stone slabs into place with a single tap and build your tower into the clouds.

Terrace is a one-thumb timing game made for two-minute waits or unhurried nights on iPhone and iPad. Land slabs dead-center to keep your footprint wide. Hang pale arches off the edge to sprout cantilevered balconies, then climb to every 10th story for a gilded keystone that widens your terrace back out.

FIVE WAYS TO PLAY

• Monument
Climb as high as your timing holds. Offset pale arches for balcony bonuses and pass floating sky markers showing your personal bests. Pause mid-tower anytime.

• Rush 25
Twenty-five seconds on the clock. Chain quick center drops to push multipliers up to ×8, freeze the timer on Aegean Freeze slabs, and sneak one last drop in before the Final Bell.

• Daily Tower
Everyone plays the exact same tower each day (resets at midnight UTC). Earn Clay, Olive, Gilded, or Cypress Laurels to build your streak. Reach Olive Laurel or higher to arm a 1-day Siesta Grace shield in case you miss a day.

• Calm Zen
Flip on Calm Zen right from the title screen for no-fail stacking with gentle edge bounces. Pause and finish whenever your tower feels complete.

• Pure Precision
Turn on Pure Precision inside Courtyard Folio for classic high-stakes stacking with tighter timing windows and no arches.

COLLECT & SHARE

• Start with Amalfi Terracotta and unlock 5 more stone palettes through play: Santorini Cobalt, Provence Lavender, Kyoto Cedar, Cinque Terre Citrus, and Marrakech Riad. No paywalls or loot boxes.
• Your best tower from each of the last 7 days sits quietly on the distant skyline behind your next run.
• Save a Monument Postcard of any finished tower, or copy a quick challenge link so friends can beat your exact score.

MADE FOR iPHONE & iPAD

• Up to 120Hz ProMotion and tuned haptics on every drop, slice, and overhang.
• Gentle acoustic chimes that respect your silent switch and mix cleanly over your music or podcasts.
• Optional iCloud sync across your Apple devices and Game Center leaderboards for Monument, Daily Tower, Rush 25, and Pure Precision.
• VoiceOver, Reduce Motion, and high-contrast shape cues built in.

No ads. No popups. No account. Plays 100% offline.
```

### Release Notes Template (App Store Connect hides "What's New" on v1.0; use starting v1.0.1+)
```text
Polished Monument, Rush 25, Daily Tower, Calm Zen, and Pure Precision across iPhone and iPad, with tuned haptics, up to 120Hz ProMotion, six unlockable stone palettes, and Monument Postcard exports. Zero ads, 100% offline.
```

### URLs & Support Contact
- **Privacy Policy URL (Live on GitHub Pages):** `https://tafokints.github.io/terrace/privacy.html` *(source: `terrace-pwa/privacy.html`)*
- **Support URL (Live on GitHub Pages):** `https://tafokints.github.io/terrace/support.html` *(source: `terrace-pwa/support.html`)*
- **Marketing URL (optional):** `https://tafokints.github.io/terrace/`
- **Copyright:** `© 2027 Daniel / Terrace` *(replace with your preferred legal name or studio LLC in App Store Connect before submitting)*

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
   - Select your Apple Developer Team (`YBS2GDU43A`) and verify `PRODUCT_BUNDLE_IDENTIFIER` (`io.github.tafokints.terrace`).
   - Confirm all 4 capabilities are active on your App ID & provisioning profile:
     1. **Game Center**
     2. **iCloud (Key-Value Storage)**
     3. **Associated Domains** (`applinks:tafokints.github.io`)
     4. **Declared Age Range** (`com.apple.developer.declared-age-range`)
4. **Live Web Companion Files (`terrace-pwa/`):**
   - `terrace-pwa/privacy.html` and `terrace-pwa/support.html` are live at `https://tafokints.github.io/terrace/privacy.html` and `https://tafokints.github.io/terrace/support.html`.
   - `terrace-pwa/.well-known/apple-app-site-association` is pre-configured for `YBS2GDU43A.io.github.tafokints.terrace` with `/terrace/` paths. Note: for iOS Universal Links to verify against `applinks:tafokints.github.io`, Apple fetches the file from domain root (`https://tafokints.github.io/.well-known/apple-app-site-association`), so copy this file into your `tafokints/tafokints.github.io` user root repository (or your custom domain root) when activating Universal Links.
5. **Create 4 Game Center Classic Leaderboards (Higher is Better) in App Store Connect → Services → Game Center:**
   - `io.github.tafokints.terrace.lb.monument` — *Monument*
   - `io.github.tafokints.terrace.lb.daily` — *Daily Tower*
   - `io.github.tafokints.terrace.lb.rush` — *Rush 25*
   - `io.github.tafokints.terrace.lb.pure` — *Pure Precision*
   *(Calm Zen is intentionally unranked.)*
6. **Storefront Screenshots & Product Page Header (Rendered in `app-store-screenshots/`):**
   - **iPhone 6.9" Display** (`1320×2868` RGB PNG) — mandatory (`app-store-screenshots/iphone-6.9/`)
   - **iPad 13" Display** (`2064×2752` RGB PNG) — mandatory (`app-store-screenshots/ipad-13/`)
   - **Product Page Header** (`3840×1646` RGB PNG) — optional (`app-store-screenshots/header/terrace_header_3840x1646.png`)
   - Verified 5-shot gallery sequence (every gameplay & postcard frame captured from genuine live runs):
     1. `01_title_courtyard.png` — *"NO ADS · PLAY OFFLINE — Stack sunlit courtyard towers."* (Live 15-story Morning Amalfi Terracotta climb with cantilevered arches, balcony lanterns, Gilded Keystone, unobstructed `THE BELLTOWER — 20` marker & contrasting mid-glide stone slab)
     2. `02_monument_climb.png` — *"Risk the ledge. Grow terraces."* (Live high-altitude Twilight Santorini Cobalt climb with cantilevered balconies, glowing lanterns & windows, ivy vines & mid-glide cobalt slab)
     3. `03_rush25_sprint.png` — *"Beat the 25-second rush."* (Live sunlit Cinque Terre Citrus Rush 25 Final-Seconds sprint with full-width Perfects, Solar Fever ×8 badge & mid-glide Coral Fiesta star slab)
     4. `04_courtyard_folio.png` — *"Unlock six stone palettes."* (Live Morning Provence Lavender tower with terrace lantern + native-parity 6-palette Folio drawer)
     5. `05_daily_postcard.png` — *"Daily towers. Postcards to share."* (Genuine played Daily #33 Cypress Laurel Monument Postcard with matching brick strip & vintage postmark)
7. **App Review Notes (Copy-Paste into App Store Connect → App Review Information):**
   ```text
   TERRACE is a 100% offline architectural stacking game requiring no account or login.

   Quick Review Guide:
   • Tap Build (or tap anywhere once a run starts) to drop moving stone slabs. Align within the tolerance window for Perfects, overhang pale arches for Courtyard Balconies, and reach every 10th story for a widening Gilded Keystone.
   • Switch between Monument, Daily Tower, and Rush 25 on the title dock, or toggle Calm Zen directly above the mode tabs.
   • Tap the book icon (top-right) to open Courtyard Folio, where you can equip stone palettes, toggle Calm Zen (no-fail), Pure Precision, or iCloud Progress Sync (Styles tab), or read the Field Guide and use Reset Local Data (Field Guide tab).
   • Photo Library write-only permission is requested only if the player taps Postcard → Save Image after a run.
   • Declared Age Range is requested only when AgeRangeService.shared.isEligibleForAgeFeatures is true in regulated jurisdictions; age signals are never persisted or transmitted off-device and never gate 4+ gameplay.
   ```
