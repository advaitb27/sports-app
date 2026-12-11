import Foundation

struct Team: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let league: League
    let name: String
    let shortName: String
    let abbreviation: String
    let conference: String
    let primaryColorHex: String
    let logoURL: URL?

    init(
        id: String? = nil,
        league: League,
        name: String,
        shortName: String,
        abbreviation: String,
        conference: String,
        primaryColorHex: String,
        logoURL: URL? = nil
    ) {
        let normalizedAbbr = abbreviation.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        self.id = id ?? "\(league.rawValue):\(normalizedAbbr)"
        self.league = league
        self.name = name
        self.shortName = shortName
        self.abbreviation = normalizedAbbr
        self.conference = conference
        self.primaryColorHex = primaryColorHex
        self.logoURL = logoURL
    }

    func matchesAbbreviation(_ candidate: String) -> Bool {
        let normalizedCandidate = Self.normalize(candidate)
        guard !normalizedCandidate.isEmpty else { return false }

        let ownAbbr = Self.normalize(self.abbreviation)
        if normalizedCandidate == ownAbbr {
            return true
        }

        return Self.canonicalAbbreviation(normalizedCandidate, league: league)
            == Self.canonicalAbbreviation(ownAbbr, league: league)
    }

    func matches(abbreviation: String, displayName: String, shortDisplayName: String) -> Bool {
        let normalizedDisplay = Self.normalize(displayName)
        let normalizedShort = Self.normalize(shortDisplayName)

        let ownName = Self.normalize(self.name)
        let ownShort = Self.normalize(self.shortName)

        if matchesAbbreviation(abbreviation) {
            return true
        }

        if !normalizedDisplay.isEmpty && (normalizedDisplay == ownName || normalizedDisplay == ownShort) {
            return true
        }

        if !normalizedShort.isEmpty && (normalizedShort == ownShort || normalizedShort == ownName) {
            return true
        }

        return false
    }

    private static func canonicalAbbreviation(_ normalizedAbbr: String, league: League) -> String {
        switch league {
        case .nba:
            switch normalizedAbbr {
            case "gs", "gsw": return "gsw"
            case "no", "nop": return "nop"
            case "ny", "nyk": return "nyk"
            case "sa", "sas": return "sas"
            case "utah", "uta": return "uta"
            case "wsh", "was": return "was"
            case "pho", "phx": return "phx"
            default: return normalizedAbbr
            }
        case .nfl:
            switch normalizedAbbr {
            case "was", "wsh": return "wsh"
            case "la", "lar": return "lar"
            case "jac", "jax": return "jax"
            default: return normalizedAbbr
            }
        case .mlb:
            switch normalizedAbbr {
            case "oak", "ath": return "ath"
            case "cws", "chw": return "chw"
            case "was", "wsh": return "wsh"
            case "az", "ari": return "ari"
            default: return normalizedAbbr
            }
        case .cfb:
            return normalizedAbbr
        }
    }

    private static func normalize(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
