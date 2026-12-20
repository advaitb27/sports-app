# Clutch — Live Sports Scores & Excitement Dashboard for iPad Pro

**Clutch** is a native iPadOS 17+ SwiftUI app designed for iPad Pro landscape mode with an OLED-black interface. It displays live scores across **NBA, NFL, College Football (CFB), and MLB**—automatically ranked from most exciting to least exciting—alongside breaking news, in-app highlight clips, and one-tap national broadcast deep links.

## Why I Built It

On busy sports nights and weekends, keeping track of games across four leagues usually means digging through cluttered apps full of ads and noise just to find out which game is actually coming down to the wire. I built Clutch as a clean, glanceable second-screen dashboard for iPad Pro that surfaces close crunch-time games and favorite teams immediately—while requiring **zero paid Apple Developer entitlements** so it can be freely sideloaded with a personal Apple ID.

## How It Works

* **Concurrent Live Data (`ESPNClient.swift`):** A Swift `actor` fetches public read-only ESPN scoreboard, news, and highlight JSON endpoints across all four leagues concurrently, with per-league fault isolation and an offline **Demo Mode** (`DemoDataProvider.swift`) for testing when no games are live.
* **Custom Excitement Ranking (`ExcitementEngine.swift`):** Every live game is scored dynamically using:
  * Sport-aware score differential (e.g., 1-possession NFL/CFB games, tight NBA 4th quarters, late MLB innings)
  * Crunch-time, overtime, and situational leverage bonuses
  * Postseason stakes, national TV boosts, and CFB ranked matchups / upset alerts
  * Favorite-team prioritization without burying a buzzer-beater thriller
  * Automatic classification into excitement tiers (`thriller`, `crunchTime`, `competitive`, `normal`) with live badges
* **National Broadcast Routing (`NationalTVRouter.swift`):** Filters out regional sports networks (RSNs) and out-of-market subscription packages, routing national TV games (ESPN, FOX, CBS/Paramount+, NBC/Peacock, TNT/Max, Prime Video, etc.) directly to their iPadOS app URL schemes with Safari web fallbacks.
* **OLED-First SwiftUI Layout:** Built with SwiftUI, Observation, and `AVPlayer` (`InAppHighlightPlayerView.swift`) for inline highlight playback and `SFSafariViewController` for articles.

## Build & Sideload

Clutch includes a GitHub Actions workflow (`.github/workflows/build-clutch-ipa.yml`) using **XcodeGen** (`Clutch/project.yml`) that compiles an unsigned `Clutch.ipa` on `macos-15`—making it easy to build and sideload even from Windows.

See [Clutch/SIDELOAD.md](Clutch/SIDELOAD.md) for full GitHub Actions + iLoader and local macOS build instructions.

## Project Structure

```text
├── .github/workflows/
│   └── build-clutch-ipa.yml       # Automated unsigned .ipa build on macOS
└── Clutch/
    ├── project.yml                # XcodeGen project specification
    ├── SIDELOAD.md                # Sideloading & local build guide
    ├── scripts/
    │   └── build_unsigned_ipa.sh  # Local Xcode build script
    └── Clutch/
        ├── App/                   # App entry point
        ├── Engine/                # ExcitementEngine & NationalTVRouter
        ├── Services/              # ESPNClient, ESPNModels, FavoritesStore
        ├── Models/                # Game, League, Team, NewsArticle, HighlightClip
        ├── ViewModels/            # DashboardViewModel
        ├── Views/                 # SwiftUI dashboard, cards, highlights, onboarding, settings
        └── Data/                  # TeamDirectory & DemoDataProvider
```
