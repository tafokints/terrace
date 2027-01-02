# TERRACE — Cozy Mediterranean Architectural Stacker

Universal native **iOS / iPadOS** (SwiftUI + SpriteKit) app and **100% offline Web PWA** with 2027 App Store compliance, automated **Cloud-Mac TestFlight CI**, **GitHub Pages HTTPS hosting**, and ready-to-upload **App Store screenshots**.

## Live Hosted URLs (GitHub Pages)
- **Playable Web App (PWA):** `https://tafokints.github.io/terrace/`
- **App Store Privacy Policy URL:** `https://tafokints.github.io/terrace/privacy.html`
- **App Store Support URL:** `https://tafokints.github.io/terrace/support.html`

## Repository Layout
- `terrace-ios/` — Native SwiftUI + SpriteKit iPhone & iPad app (`v36`, 120Hz ProMotion, Core Haptics, `AVAudioEngine` courtyard synth, Game Center, iCloud KVS, `PrivacyInfo.xcprivacy`, `ITSAppUsesNonExemptEncryption = false`, and 2027 `DeclaredAgeRange` compliance via `AgeAssuranceManager.swift`).
- `terrace-ios/APP_STORE_LAUNCH_KIT.md` — Copy-paste App Store Connect metadata (**Name:** `Terrace: Tower Stacker`, **Subtitle:** `Cozy One-Tap Block Drop`, **Promo Text**, **Keywords**, **Description**, **2027 Age Rating Questionnaire answers**, **EU DSA guide**, and **App Review Notes**).
- `terrace-pwa/` — Zero-dependency offline PWA (`privacy.html`, `support.html`, `sw.js`, `manifest.webmanifest`, `.well-known/apple-app-site-association`, local WOFF2 fonts & WebP assets).
- `app-store-screenshots/` — Ready-to-upload App Store Connect artwork:
  - `iphone-6.9/` — 5 RGB PNGs at `1320×2868`
  - `ipad-13/` — 5 RGB PNGs at `2064×2752`
  - `header/` — 1 Product Page Header RGB PNG at `3840×1646`
- `.github/workflows/ios-testflight.yml` — Compiles, signs, and uploads TERRACE to **TestFlight / App Store Connect** on a GitHub-hosted Mac (**no local Mac required**).
- `.github/workflows/deploy-web.yml` — Auto-deploys `terrace-pwa/` to GitHub Pages over HTTPS.

---

## Ship to the App Store Without a Mac (4 Steps)

1. **Enroll in the Apple Developer Program** ($99/year at [developer.apple.com](https://developer.apple.com)) and note your **10-character Team ID**.
2. **Configure Apple Developer Portal & App Store Connect (in any browser):**
   - **Identifiers → App IDs:** Register `io.github.tafokints.terrace` with **Game Center**, **iCloud (Key-Value Storage)**, **Associated Domains**, and **Declared Age Range** enabled.
   - **Certificates & Profiles:** Create an **Apple Distribution** certificate (export as `.p12` — can be generated in-browser or with OpenSSL CSR) and an **App Store Connect** provisioning profile (`.mobileprovision`) for your App ID.
   - **App Store Connect → Users and Access → Integrations → App Store Connect API:** Generate an API Key (`.p8` file, `Key ID`, and `Issuer ID`) with **App Manager** role.
   - **App Store Connect → Apps → New App:** Paste the Name, Subtitle, Description, Keywords, Privacy Policy URL, Support URL, 2027 Age Rating answers, and 4 Game Center leaderboards from [`terrace-ios/APP_STORE_LAUNCH_KIT.md`](./terrace-ios/APP_STORE_LAUNCH_KIT.md), and upload the PNGs from `app-store-screenshots/`.
   - `terrace-pwa/.well-known/apple-app-site-association` is pre-configured for `YBS2GDU43A.io.github.tafokints.terrace` (for Universal Links on `applinks:tafokints.github.io`, also publish this file at domain root `https://tafokints.github.io/.well-known/apple-app-site-association` in the `tafokints/tafokints.github.io` repo or on your custom domain root).
3. **Add 7 GitHub Actions Secrets** (`Settings → Secrets and variables → Actions → New repository secret`):

| Secret Name | Value |
|---|---|
| `APPLE_TEAM_ID` | Your 10-character Apple Developer Team ID |
| `BUILD_CERTIFICATE_BASE64` | Base64-encoded Apple Distribution `.p12` certificate |
| `P12_PASSWORD` | Password protecting the `.p12` file |
| `PROVISIONING_PROFILE_BASE64` | Base64-encoded App Store `.mobileprovision` profile |
| `ASC_KEY_ID` | App Store Connect API Key ID |
| `ASC_ISSUER_ID` | App Store Connect API Issuer UUID |
| `ASC_PRIVATE_KEY_BASE64` | Base64-encoded `AuthKey_<ID>.p8` file |

4. **Trigger the Cloud-Mac Upload:**
   - Open **Actions → Build & Upload TERRACE iOS → Run workflow**.
   - Select `upload_to_testflight = true` and `macos_runner = macos-26` (or `macos-15`).
   - Within ~5 minutes, your signed build appears in **App Store Connect → TestFlight** ready to attach and click **Submit for Review**!
