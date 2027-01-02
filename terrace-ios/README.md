# TERRACE (Native iOS & iPadOS — SwiftUI + SpriteKit)

Universal native iPhone & iPad implementation of **TERRACE v36** engineered for 2027 App Store Review compliance and ProMotion craft:

- **120Hz ProMotion** (`CADisableMinimumFrameDurationOnPhone = true` in `Info.plist` + `preferredFramesPerSecond = 120`)
- **Core Haptics** (`CHHapticEngine` + `UIImpactFeedbackGenerator` envelopes for shear, perfect, balcony, keystone, and tactile UI detents)
- **Native `AVAudioEngine` Courtyard Synth** (`.ambient` audio session with 24-voice mixed courtyard bus, dry UI foley bus, LRU buffer cache, and route/interruption/media-reset recovery)
- **Game Center & iCloud Sync** (`GKLocalPlayer` leaderboards with persisted offline retry queue + `NSUbiquitousKeyValueStore` for Bests, Daily Streak, Courtyard Laurels, unlocked/active stone palettes, and 7-day Skyline silhouettes)
- **2027 Regional Age Assurance** (`AgeAssuranceManager` using Apple's `DeclaredAgeRange` API on iOS 26.2+ with `com.apple.developer.declared-age-range` entitlement for California AB 1043, Texas SB 2420, and Brazil — strictly in-memory, zero prompts outside regulated regions, never blocks 4+ play)
- **Shared Daily Tower** (deterministic Mulberry32 seed matching the web PWA, 15m UTC rollover & 1-day Siesta Grace) + **5-Row Vertical Silhouette Copy** & **1080×1920 ShareLink Postcard**
- **v36 Courtyard Folio & Pillars:** 3 wide arch tabs (`Monument` with Calm Flow Zen & Pure Precision toggles / `Daily` / `Rush 25` with Solar Fever, Final Bell bullet-time, Medals & Stamp-Pop Tally), In-Sky Horizon Ribbons, Floor-3 Arch Counterbalance (`Sun-Span Terrace`) + Double-Loggia, and the **Courtyard Folio** (6 stone palettes (5 unlockable) & Courtyard Laurels)

> **Full App Store Submission & 2027 Compliance Pack:** See [`APP_STORE_LAUNCH_KIT.md`](./APP_STORE_LAUNCH_KIT.md) for copy-paste App Store Name, Subtitle, Description, 100-byte Keywords, 2027 Age Rating Questionnaire answers, EU DSA Trader guide, Privacy Nutrition Label, and App Review Notes.

## Open & Run on Your Mac / iPhone / iPad

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) and **Xcode 26.2+** (note: Apple requires **Xcode 27+ / iOS 27 SDK** for App Store uploads starting **April 2027**).
2. Generate the Xcode project:
   ```bash
   cd terrace-ios
   xcodegen generate
   open Terrace.xcodeproj
   ```
3. In Xcode → **Signing & Capabilities**:
   - Select your Apple Developer Team and customize `PRODUCT_BUNDLE_IDENTIFIER` (`io.github.tafokints.terrace`) if needed.
   - Verify **Game Center**, **iCloud (Key-Value Storage)**, **Associated Domains** (`applinks:tafokints.github.io`), and **Declared Age Range** capabilities are checked.
   - `terrace-pwa/.well-known/apple-app-site-association` is configured for `YBS2GDU43A.io.github.tafokints.terrace` (host at `https://tafokints.github.io/.well-known/apple-app-site-association` in the user root repo for Universal Links), and `privacy.html` & `support.html` are hosted live on HTTPS GitHub Pages at `https://tafokints.github.io/terrace/`.
   - `Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption = false`, and all 5 OFL fonts are already bundled.
4. Connect your iPhone or iPad and hit **Run (⌘R)**.

## App Store Connect Leaderboards

Create 4 Classic Leaderboards (Higher is Better) matching `GameMode.leaderboardID` (Calm Flow Zen is intentionally unranked):
- `io.github.tafokints.terrace.lb.monument`
- `io.github.tafokints.terrace.lb.daily`
- `io.github.tafokints.terrace.lb.rush`
- `io.github.tafokints.terrace.lb.pure`
