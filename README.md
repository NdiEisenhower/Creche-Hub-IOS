# CrecheHub iOS

Native SwiftUI + `WKWebView` iOS application for [CrecheHub](https://daycare.cagisys.com/) (`https://daycare.cagisys.com/`), structured with Fastlane, Fastlane Match, and GitHub Actions CI/CD following the workflow of `Block-Fusion-IOS`.

## Features

- **Native Top Action Bar**: Dynamic page title, browser back/forward navigation, reload/stop, progress indicator, native iOS Share sheet, and a persistent **Settings** button.
- **Native Bottom Navigation Bar**: Five persistent tabs (**Home**, **Parent**, **Staff**, **Checklist**, **Apply**) that preserve portal sessions and cookies across tab switches.
- **Offline Native Daily Checklist & Emergency Card**: Morning daycare bag checklist (with daily auto-reset), teacher notes, and an offline Child & Creche Emergency Card with one-tap calling and allergy notes.
- **Native Settings Screen**:
  - Default startup tab selection
  - Parent portal language picker (English, isiZulu, Sesotho, Tshivenda, Xitsonga, Afrikaans)
  - Weekday local iOS Drop-Off & Pick-Up reminders (`UserNotifications`)
  - Appearance mode (System / Light / Dark), adjustable portal text size (85%–130%), and Haptic Feedback toggle
  - Optional Face ID / Touch ID App Lock (`LocalAuthentication`)
  - Clear website cache & cookies, SA ID login help, and in-app POPIA Privacy Policy viewer
- **Seamless Web Integration**: Hides the Safari "Add to Home Screen" PWA modal inside the native app, supports pull-to-refresh, PDF/document downloads to the iOS share sheet, external links in `SFSafariViewController`, and native `tel:` / `mailto:` / `whatsapp:` handling.

## Project Configuration

| Setting | Value |
| --- | --- |
| Xcode Project | `CrecheHub.xcodeproj` |
| Scheme | `CrecheHub` |
| Bundle Identifier | `com.cagisys.crechehub` |
| Apple Team ID | `4J687JQ55J` |
| Deployment Target | iOS 15.0 (iPhone & iPad) |
| Match Repository | `https://github.com/NdiEisenhower/Creche-Hub-IOS-match.git` |

> If you register a different Bundle ID in App Store Connect, update `PRODUCT_BUNDLE_IDENTIFIER` in `CrecheHub.xcodeproj/project.pbxproj`, `CrecheHub/App/Info.plist`, `fastlane/Appfile`, `fastlane/Matchfile`, and `APP_IDENTIFIER` in `fastlane/Fastfile`.

## Setting Up the Fastlane Match Repository (`Creche-Hub-IOS-match`)

Create a **private** empty repository on GitHub at:

`https://github.com/NdiEisenhower/Creche-Hub-IOS-match`

1. Go to https://github.com/new
2. Repository name: `Creche-Hub-IOS-match`
3. Visibility: **Private**
4. Initialize with a `main` branch (or check **Add a README file** so `main` exists).
5. In App Store Connect, register the App ID `com.cagisys.crechehub` and create the `CrecheHub` app record.
6. In `NdiEisenhower/Creche-Hub-IOS` → **Settings → Secrets and variables → Actions**, add the same 5 repository secrets used in `Block-Fusion-IOS`:
   - `APP_STORE_CONNECT_KEY_ID`
   - `APP_STORE_CONNECT_ISSUER_ID`
   - `APP_STORE_CONNECT_KEY_CONTENT`
   - `MATCH_GIT_TOKEN` (PAT with `repo` access to `Creche-Hub-IOS-match`)
   - `MATCH_PASSWORD` (encryption passphrase for Match certificates)
7. Run the **Set up Fastlane Match** workflow manually from the **Actions** tab (`workflow_dispatch`) to generate/sync the App Store certificate and provisioning profile into `Creche-Hub-IOS-match`.
8. Subsequent pushes to `main` (or manual runs of **Deploy to TestFlight**) will automatically build, sign, increment the build number, upload to TestFlight, and sync metadata.

## Workflows

- `.github/workflows/main.yml` — Builds and uploads signed builds to TestFlight (`bundle exec fastlane beta`).
- `.github/workflows/setup-match.yml` — One-time / on-demand Fastlane Match provisioning setup (`bundle exec fastlane setup_match`).
- `.github/workflows/upload-metadata.yml` — Syncs App Store metadata (`bundle exec fastlane upload_metadata`).
- `.github/workflows/build-check.yml` — Unsigned iOS Simulator build verification on pull requests and manual runs.
