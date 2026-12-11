import Foundation
#if canImport(UIKit)
import UIKit
#endif

struct NationalBroadcast: Hashable, Sendable {
    let displayName: String
    let buttonTitle: String
    let appSchemeURL: URL
    let fallbackWebURL: URL
    let accentColorHex: String

    init(
        displayName: String,
        buttonTitle: String? = nil,
        appSchemeURL: URL,
        fallbackWebURL: URL,
        accentColorHex: String
    ) {
        self.displayName = displayName
        self.buttonTitle = buttonTitle ?? "Watch on \(displayName)"
        self.appSchemeURL = appSchemeURL
        self.fallbackWebURL = fallbackWebURL
        self.accentColorHex = accentColorHex
    }
}

enum NationalTVRouter {
    static let requiredQuerySchemes: [String] = [
        "sportscenter",
        "max",
        "foxsports",
        "peacock",
        "cbs",
        "paramountplus",
        "aiv",
        "nfl",
        "mlb",
        "nba",
        "thecw",
        "videos"
    ]

    private struct NetworkRoute: Sendable {
        let displayName: String
        let appScheme: String
        let fallbackWeb: String
        let accentColorHex: String
    }

    /// Explicit blocklist for RSNs and out-of-market subscription packages.
    /// Checked on every normalized token before allowlist lookup.
    private static let blockedKeywords: [String] = [
        "league pass",
        "mlb.tv",
        "mlb tv",
        "extra innings",
        "sunday ticket",
        "espn+",
        "espn plus",
        "bally",
        "fanduel",
        "fdsn",
        "nbc sports",
        "nbcs",
        "sportsnet",
        "spectrum",
        "nesn",
        "yes",
        "msg",
        "altitude",
        "masn",
        "sny",
        "marquee",
        "monumental",
        "root",
        "chsn",
        "space city",
        "at&t sportsnet",
        "att sportsnet",
        "rsn",
        "regional",
        "local",
        "radio",
        "sirius"
    ]

    private static let espnAppScheme = "sportscenter://"
    private static let espnWeb = "https://www.espn.com/watch/"
    private static let espnHex = "#D00000"

    private static let maxAppScheme = "max://"
    private static let maxWeb = "https://play.max.com"
    private static let maxHex = "#002BE7"

    private static let foxAppScheme = "foxsports://"
    private static let foxWeb = "https://www.foxsports.com/live"
    private static let foxHex = "#0033A0"

    private static let peacockAppScheme = "peacock://"
    private static let peacockWeb = "https://www.peacocktv.com"
    private static let peacockHex = "#F5A623"

    private static let paramountAppScheme = "paramountplus://"
    private static let paramountWeb = "https://www.paramountplus.com"
    private static let paramountHex = "#0064FF"

    private static let primeAppScheme = "aiv://"
    private static let primeWeb = "https://www.amazon.com/gp/video/storefront"
    private static let primeHex = "#00A8E1"

    private static let nflAppScheme = "nfl://"
    private static let nflWeb = "https://www.nfl.com/network/watch/"
    private static let nflHex = "#013369"

    private static let mlbAppScheme = "mlb://"
    private static let mlbWeb = "https://www.mlb.com/network"
    private static let mlbHex = "#BF0D3E"

    private static let nbaAppScheme = "nba://"
    private static let nbaWeb = "https://www.nba.com/watch/nba-tv"
    private static let nbaHex = "#1D428A"

    private static let cwAppScheme = "thecw://"
    private static let cwWeb = "https://www.cwtv.com"
    private static let cwHex = "#2ECC71"

    private static let appleTVAppScheme = "videos://"
    private static let appleTVWeb = "https://tv.apple.com"
    private static let appleTVHex = "#A3AAAE"

    /// Exact normalized network name allowlist. Never use substring matching for national networks.
    private static let allowlist: [String: NetworkRoute] = [
        // ESPN / Disney family
        "espn": NetworkRoute(displayName: "ESPN", appScheme: espnAppScheme, fallbackWeb: espnWeb, accentColorHex: espnHex),
        "espn2": NetworkRoute(displayName: "ESPN2", appScheme: espnAppScheme, fallbackWeb: espnWeb, accentColorHex: espnHex),
        "espnu": NetworkRoute(displayName: "ESPNU", appScheme: espnAppScheme, fallbackWeb: espnWeb, accentColorHex: espnHex),
        "abc": NetworkRoute(displayName: "ABC", appScheme: espnAppScheme, fallbackWeb: espnWeb, accentColorHex: espnHex),
        "sec network": NetworkRoute(displayName: "SEC Network", appScheme: espnAppScheme, fallbackWeb: espnWeb, accentColorHex: espnHex),
        "secn": NetworkRoute(displayName: "SEC Network", appScheme: espnAppScheme, fallbackWeb: espnWeb, accentColorHex: espnHex),
        "acc network": NetworkRoute(displayName: "ACC Network", appScheme: espnAppScheme, fallbackWeb: espnWeb, accentColorHex: espnHex),
        "accn": NetworkRoute(displayName: "ACC Network", appScheme: espnAppScheme, fallbackWeb: espnWeb, accentColorHex: espnHex),

        // TNT / Warner / Max family
        "tnt": NetworkRoute(displayName: "TNT", appScheme: maxAppScheme, fallbackWeb: maxWeb, accentColorHex: maxHex),
        "tbs": NetworkRoute(displayName: "TBS", appScheme: maxAppScheme, fallbackWeb: maxWeb, accentColorHex: maxHex),
        "trutv": NetworkRoute(displayName: "truTV", appScheme: maxAppScheme, fallbackWeb: maxWeb, accentColorHex: maxHex),
        "tru tv": NetworkRoute(displayName: "truTV", appScheme: maxAppScheme, fallbackWeb: maxWeb, accentColorHex: maxHex),
        "max": NetworkRoute(displayName: "Max", appScheme: maxAppScheme, fallbackWeb: maxWeb, accentColorHex: maxHex),

        // FOX family
        "fox": NetworkRoute(displayName: "FOX", appScheme: foxAppScheme, fallbackWeb: foxWeb, accentColorHex: foxHex),
        "fs1": NetworkRoute(displayName: "FS1", appScheme: foxAppScheme, fallbackWeb: foxWeb, accentColorHex: foxHex),
        "fox sports 1": NetworkRoute(displayName: "FS1", appScheme: foxAppScheme, fallbackWeb: foxWeb, accentColorHex: foxHex),
        "fs2": NetworkRoute(displayName: "FS2", appScheme: foxAppScheme, fallbackWeb: foxWeb, accentColorHex: foxHex),
        "fox sports 2": NetworkRoute(displayName: "FS2", appScheme: foxAppScheme, fallbackWeb: foxWeb, accentColorHex: foxHex),
        "btn": NetworkRoute(displayName: "BTN", appScheme: foxAppScheme, fallbackWeb: foxWeb, accentColorHex: foxHex),
        "big ten network": NetworkRoute(displayName: "BTN", appScheme: foxAppScheme, fallbackWeb: foxWeb, accentColorHex: foxHex),

        // NBC / Peacock family
        "nbc": NetworkRoute(displayName: "NBC", appScheme: peacockAppScheme, fallbackWeb: peacockWeb, accentColorHex: peacockHex),
        "peacock": NetworkRoute(displayName: "Peacock", appScheme: peacockAppScheme, fallbackWeb: peacockWeb, accentColorHex: peacockHex),

        // CBS / Paramount+ family
        "cbs": NetworkRoute(displayName: "CBS", appScheme: paramountAppScheme, fallbackWeb: paramountWeb, accentColorHex: paramountHex),
        "cbssn": NetworkRoute(displayName: "CBSSN", appScheme: paramountAppScheme, fallbackWeb: paramountWeb, accentColorHex: paramountHex),
        "cbs sports network": NetworkRoute(displayName: "CBSSN", appScheme: paramountAppScheme, fallbackWeb: paramountWeb, accentColorHex: paramountHex),
        "paramount+": NetworkRoute(displayName: "Paramount+", appScheme: paramountAppScheme, fallbackWeb: paramountWeb, accentColorHex: paramountHex),
        "paramount plus": NetworkRoute(displayName: "Paramount+", appScheme: paramountAppScheme, fallbackWeb: paramountWeb, accentColorHex: paramountHex),

        // Amazon Prime Video
        "prime video": NetworkRoute(displayName: "Prime Video", appScheme: primeAppScheme, fallbackWeb: primeWeb, accentColorHex: primeHex),
        "amazon": NetworkRoute(displayName: "Prime Video", appScheme: primeAppScheme, fallbackWeb: primeWeb, accentColorHex: primeHex),
        "amazon prime": NetworkRoute(displayName: "Prime Video", appScheme: primeAppScheme, fallbackWeb: primeWeb, accentColorHex: primeHex),
        "amazon prime video": NetworkRoute(displayName: "Prime Video", appScheme: primeAppScheme, fallbackWeb: primeWeb, accentColorHex: primeHex),

        // NFL Network
        "nfl network": NetworkRoute(displayName: "NFL Network", appScheme: nflAppScheme, fallbackWeb: nflWeb, accentColorHex: nflHex),
        "nfln": NetworkRoute(displayName: "NFL Network", appScheme: nflAppScheme, fallbackWeb: nflWeb, accentColorHex: nflHex),

        // MLB Network
        "mlb network": NetworkRoute(displayName: "MLB Network", appScheme: mlbAppScheme, fallbackWeb: mlbWeb, accentColorHex: mlbHex),
        "mlbn": NetworkRoute(displayName: "MLB Network", appScheme: mlbAppScheme, fallbackWeb: mlbWeb, accentColorHex: mlbHex),

        // NBA TV (national linear channel; NBA League Pass is explicitly blocked above)
        "nba tv": NetworkRoute(displayName: "NBA TV", appScheme: nbaAppScheme, fallbackWeb: nbaWeb, accentColorHex: nbaHex),
        "nbatv": NetworkRoute(displayName: "NBA TV", appScheme: nbaAppScheme, fallbackWeb: nbaWeb, accentColorHex: nbaHex),

        // The CW
        "cw": NetworkRoute(displayName: "The CW", appScheme: cwAppScheme, fallbackWeb: cwWeb, accentColorHex: cwHex),
        "the cw": NetworkRoute(displayName: "The CW", appScheme: cwAppScheme, fallbackWeb: cwWeb, accentColorHex: cwHex),

        // Apple TV+
        "apple tv+": NetworkRoute(displayName: "Apple TV+", appScheme: appleTVAppScheme, fallbackWeb: appleTVWeb, accentColorHex: appleTVHex),
        "apple tv plus": NetworkRoute(displayName: "Apple TV+", appScheme: appleTVAppScheme, fallbackWeb: appleTVWeb, accentColorHex: appleTVHex)
    ]

    static func nationalBroadcast(for broadcasts: [BroadcastInfo]) -> NationalBroadcast? {
        guard !broadcasts.isEmpty else { return nil }

        let videoBroadcasts = broadcasts.filter { broadcast in
            broadcast.type?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() != "radio"
        }
        guard !videoBroadcasts.isEmpty else { return nil }

        // First pass: prioritize entries explicitly tagged as national market.
        for broadcast in videoBroadcasts where broadcast.market?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == "national" {
            if let match = nationalBroadcast(forNetworkName: broadcast.network) {
                return match
            }
        }

        // Second pass: inspect remaining broadcasts (still strictly gated by blocklist + exact allowlist).
        for broadcast in videoBroadcasts {
            if let match = nationalBroadcast(forNetworkName: broadcast.network) {
                return match
            }
        }

        return nil
    }

    static func nationalBroadcast(forNetworkName name: String) -> NationalBroadcast? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let separators = CharacterSet(charactersIn: "/,|;")
        let rawTokens = trimmed.components(separatedBy: separators)

        for rawToken in rawTokens {
            let normalized = normalizeToken(rawToken)
            guard !normalized.isEmpty else { continue }
            guard !isBlocked(normalized) else { continue }

            if let route = allowlist[normalized],
               let appURL = URL(string: route.appScheme),
               let webURL = URL(string: route.fallbackWeb) {
                return NationalBroadcast(
                    displayName: route.displayName,
                    appSchemeURL: appURL,
                    fallbackWebURL: webURL,
                    accentColorHex: route.accentColorHex
                )
            }
        }

        return nil
    }

    @MainActor
    static func open(_ broadcast: NationalBroadcast) {
        #if canImport(UIKit)
        let application = UIApplication.shared
        if application.canOpenURL(broadcast.appSchemeURL) {
            application.open(broadcast.appSchemeURL, options: [:]) { success in
                if !success {
                    Task { @MainActor in
                        UIApplication.shared.open(broadcast.fallbackWebURL, options: [:], completionHandler: nil)
                    }
                }
            }
        } else {
            application.open(broadcast.fallbackWebURL, options: [:], completionHandler: nil)
        }
        #endif
    }

    private static func normalizeToken(_ token: String) -> String {
        let lowered = token
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        let parts = lowered.split(whereSeparator: { $0.isWhitespace })
        return parts.joined(separator: " ")
    }

    private static func isBlocked(_ normalizedToken: String) -> Bool {
        for keyword in blockedKeywords {
            if normalizedToken.contains(keyword) {
                return true
            }
        }
        return false
    }
}
