# App Store Connect & Firebase Setup Guide — Creche Hub (iOS)

## 1. App Store Connect App Record
| Field | Value |
| --- | --- |
| **Platform** | iOS |
| **App Name** | `Creche Hub` |
| **Subtitle** | `Parent & Staff Creche Portal` |
| **Primary Language** | English (U.K.) (`en-GB`) |
| **Bundle ID** | `com.eisen.crechehub` |
| **SKU** | `crechehub-ios-01` |
| **Team ID** | `4J687JQ55J` |
| **Primary Category** | Education |
| **Secondary Category** | Lifestyle |
| **Age Rating** | 4+ (No objectionable content) |
| **Pricing** | Free |

---

## 2. URLs & Contact Information
| Field | Value |
| --- | --- |
| **Privacy Policy URL** | `https://daycare.cagisys.com/privacy.php` |
| **Support URL** | `https://daycare.cagisys.com/` |
| **Marketing URL** | `https://daycare.cagisys.com/` |
| **Support Email** | `support@cagisys.com` |
| **Copyright** | `© 2026 Cagisys. All rights reserved.` |

---

## 3. Promotional Text & Keywords
- **Promotional Text (max 170 chars):**
  `Simple, powerful childcare management for modern creches — connect parents, teachers & admins in one app.`
- **Keywords (max 100 chars):**
  `creche,daycare,preschool,childcare,parent,portal,attendance,south africa,fees,reports,checklist`

---

## 4. App Privacy (Nutrition Label) Answers
When filling out **App Privacy** in App Store Connect:
- **Contact Info** (Name, Phone Number) — *Collected, Linked to User, Used for App Functionality* (Parent/Staff sign-in)
- **User ID** (SA ID / Staff ID) — *Collected, Linked to User, Used for App Functionality*
- **Product Interaction / Usage Data** — *Collected via Firebase Analytics, Not Linked to Identity (or Analytics)*
- **Diagnostics / Crash Data** — *Collected via Firebase*
- **Tracking:** **No** (The app does not use IDFA or track users across third-party apps/websites).

---

## 5. Export Compliance & Content Rights
- **Does your app use encryption?** Yes (standard HTTPS/TLS + Keychain) → **Exempt** (`ITSAppUsesNonExemptEncryption = NO` is already set in `Info.plist`).
- **Third-Party Content:** Confirm you own/operate `daycare.cagisys.com`.

---

## 6. App Review Information (Important for Fast Approval)
- **Sign-In Required:** **Yes** — Provide a working demo **Parent** (and/or **Staff**) account in App Store Connect → **App Review Information → Sign-In Information** so Apple's reviewer can test the logged-in portal.
- **Demo Notes for Reviewer:**
  > "Creche Hub is the companion iOS app for daycare.cagisys.com. It provides native Parent and Staff sign-in with iOS Keychain + Face ID, an offline Morning Bag Checklist & Emergency Contact Card, local weekday drop-off/pick-up reminders, QuickLook PDF viewing for fee statements/report cards, and Firebase Push Notifications. Tap Parent or Staff on the Home tab to sign in with the demo credentials above, or tap Checklist to test offline features without signing in."

---

## 7. Where to Find the File for Firebase Push Notifications (APNs `.p8` Key)
Firebase needs an **Apple Push Notification Authentication Key (`.p8`)** from your Apple Developer account:

1. Sign in to **Apple Developer Portal**: https://developer.apple.com/account/resources/authkeys/list
2. Go to **Certificates, Identifiers & Profiles → Keys** and click **+** (Create a key).
3. Enter Key Name: `CrecheHub APNs Key`.
4. Check **Apple Push Notifications service (APNs)** → click **Configure** → select **Sandbox & Production** (or **Team Scoped (All Topics)**) → **Save**.
5. Click **Continue** → **Register** → **Download**.
   - You will get a file named **`AuthKey_XXXXXXXXXX.p8`** (save it safely; Apple only lets you download it once!).
   - Note the **10-character Key ID** (`XXXXXXXXXX`) and your **Team ID** (`4J687JQ55J`).
6. Open **Firebase Console** (`creche-hub` project) → **Project Settings (gear icon) → Cloud Messaging → Apple app configuration** → find `Creche Hub IOS` (`com.eisen.crechehub`).
7. Under **APNs Authentication Key**, click **Upload**, select your `AuthKey_XXXXXXXXXX.p8` file, enter the **Key ID** and **Team ID (`4J687JQ55J`)**, and click **Upload**.
8. Also ensure **Push Notifications** capability is enabled on `com.eisen.crechehub` under **Apple Developer Portal → Identifiers → `com.eisen.crechehub`**.
