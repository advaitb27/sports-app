# Sideloading Clutch onto iPad Pro (via iLoader)

**Clutch** is a native iPadOS 17+ SwiftUI app designed for iPad Pro landscape mode with **zero paid Apple Developer entitlements** (no Push Notifications, no App Groups, no iCloud, no Associated Domains). You can freely sign and sideload it onto your iPad Pro with a personal Apple ID using **iLoader**.

---

## Option A: GitHub Actions + iLoader (Windows or Mac — Recommended)

Because iPadOS `.ipa` binaries must be compiled with Xcode on macOS, this repository includes a GitHub Actions workflow (`.github/workflows/build-clutch-ipa.yml`) that builds an unsigned `Clutch.ipa` on `macos-15`.

### 1. Build & Download `Clutch.ipa`
1. Push your branch to GitHub and open the **Actions** tab.
2. Select **Build Clutch Unsigned IPA** in the left sidebar.
3. Click **Run workflow** (or open the latest green run triggered by your push).
4. Scroll to **Artifacts** and download **`Clutch-ipa`**.
5. Unzip the downloaded archive to extract **`Clutch.ipa`**.

### 2. Sideload onto iPad Pro with iLoader
1. Connect your iPad Pro to your computer via USB-C and tap **Trust This Computer** on the iPad if prompted.
2. Open **iLoader**.
3. Drag and drop **`Clutch.ipa`** into iLoader (or click **Select IPA** and pick `Clutch.ipa`).
4. Sign in with your Apple ID when prompted so iLoader can locally sign the `.ipa` for your iPad Pro.
5. Click **Install / Sideload** and wait for installation to finish.

### 3. Trust the Developer Profile on iPadOS
1. On your iPad Pro, go to **Settings → General → VPN & Device Management**.
2. Tap your Apple ID under **Developer App**.
3. Tap **Trust "<Your Apple ID>"** → **Trust**.
4. Return to the Home Screen and launch **Clutch**.

> **7-Day Refresh:** Free Apple ID signatures expire after 7 days. Re-sideloading `Clutch.ipa` with iLoader refreshes it without losing your favorite teams.

---

## Option B: Local macOS Build + iLoader

If you have a Mac with Xcode 15.4+ and Homebrew:

```bash
# 1. Install XcodeGen (one-time)
brew install xcodegen

# 2. Generate the project and build the unsigned IPA
chmod +x Clutch/scripts/build_unsigned_ipa.sh
./Clutch/scripts/build_unsigned_ipa.sh
```

The unsigned package will be created at:

```text
Clutch/build/Clutch.ipa
```

Sideload `Clutch/build/Clutch.ipa` onto your iPad Pro with **iLoader** and trust your developer profile in **Settings → General → VPN & Device Management**.

---

## Notes
- **Zero Paid Entitlements:** Uses only standard iPadOS frameworks (`SwiftUI`, `Foundation`, `Observation`, `UIKit`, `SafariServices`) and public read-only ESPN JSON endpoints.
- **Demo Mode:** If you test Clutch when no live games are playing, open **Settings (gear icon)** in the top-right corner and toggle **Demo Mode** ON to preview live thrillers, excitement sorting, National TV buttons, and breaking news offline.
