import Foundation

/// Decodes JSON values that ESPN may return as either a String, Int, or Double.
struct FlexibleString: Decodable, Sendable, Hashable {
    let value: String

    init(value: String) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let stringValue = try? container.decode(String.self) {
            self.value = stringValue
        } else if let intValue = try? container.decode(Int.self) {
            self.value = String(intValue)
        } else if let doubleValue = try? container.decode(Double.self) {
            if doubleValue.rounded() == doubleValue {
                self.value = String(Int(doubleValue))
            } else {
                self.value = String(doubleValue)
            }
        } else {
            self.value = ""
        }
    }
}

/// Decodes JSON integers that ESPN may return as Int, Double, or numeric String without failing decoding.
struct FlexibleInt: Decodable, Sendable, Hashable {
    let value: Int?

    init(value: Int?) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let intValue = try? container.decode(Int.self) {
            self.value = intValue
        } else if let doubleValue = try? container.decode(Double.self) {
            self.value = Int(doubleValue)
        } else if let stringValue = try? container.decode(String.self) {
            let trimmed = stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if let intValue = Int(trimmed) {
                self.value = intValue
            } else if let doubleValue = Double(trimmed) {
                self.value = Int(doubleValue)
            } else {
                self.value = nil
            }
        } else {
            self.value = nil
        }
    }
}

/// Decodes JSON doubles that ESPN may return as Double, Int, or numeric String without failing decoding.
struct FlexibleDouble: Decodable, Sendable, Hashable {
    let value: Double?

    init(value: Double?) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let doubleValue = try? container.decode(Double.self) {
            self.value = doubleValue
        } else if let intValue = try? container.decode(Int.self) {
            self.value = Double(intValue)
        } else if let stringValue = try? container.decode(String.self) {
            let trimmed = stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            self.value = Double(trimmed)
        } else {
            self.value = nil
        }
    }
}

/// Decodes a JSON array while safely skipping individual malformed elements.
struct LossyArray<Element: Decodable>: Decodable {
    let elements: [Element]

    private struct IgnoredElement: Decodable {}

    init(elements: [Element] = []) {
        self.elements = elements
    }

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var decoded: [Element] = []
        if let count = container.count {
            decoded.reserveCapacity(count)
        }
        while !container.isAtEnd {
            if let element = try? container.decode(Element.self) {
                decoded.append(element)
            } else {
                _ = try? container.decode(IgnoredElement.self)
            }
        }
        self.elements = decoded
    }
}

extension LossyArray: Sendable where Element: Sendable {}

// MARK: - Scoreboard DTOs

struct ESPNScoreboardResponse: Decodable, Sendable {
    let events: LossyArray<ESPNEvent>?
}

struct ESPNEvent: Decodable, Sendable {
    let id: FlexibleString?
    let date: String?
    let name: String?
    let shortName: String?
    let season: ESPNSeason?
    let competitions: [ESPNCompetition]?
    let status: ESPNStatus?
}

struct ESPNSeason: Decodable, Sendable {
    let year: FlexibleInt?
    let type: FlexibleInt?
    let slug: String?
}

struct ESPNCompetition: Decodable, Sendable {
    let id: FlexibleString?
    let date: String?
    let venue: ESPNVenue?
    let competitors: [ESPNCompetitor]?
    let status: ESPNStatus?
    let broadcasts: [ESPNBroadcast]?
    let geoBroadcasts: [ESPNGeoBroadcast]?
    let situation: ESPNSituation?
    let highlights: LossyArray<ESPNVideo>?
    let headlines: LossyArray<ESPNCompetitionHeadline>?
}

struct ESPNCompetitionHeadline: Decodable, Sendable {
    let description: String?
    let shortLinkText: String?
    let video: LossyArray<ESPNVideo>?
}

struct ESPNVenue: Decodable, Sendable {
    let fullName: String?
}

struct ESPNCompetitor: Decodable, Sendable {
    let id: FlexibleString?
    let homeAway: String?
    let winner: Bool?
    let score: FlexibleString?
    let team: ESPNTeam?
    let curatedRank: ESPNCuratedRank?
    let records: [ESPNRecord]?
}

struct ESPNTeam: Decodable, Sendable {
    let id: FlexibleString?
    let abbreviation: String?
    let displayName: String?
    let shortDisplayName: String?
    let name: String?
    let location: String?
    let color: String?
    let logo: String?
    let logos: [ESPNTeamLogo]?
}

struct ESPNTeamLogo: Decodable, Sendable {
    let href: String?
}

struct ESPNCuratedRank: Decodable, Sendable {
    let current: FlexibleInt?
}

struct ESPNRecord: Decodable, Sendable {
    let name: String?
    let type: String?
    let summary: String?
}

struct ESPNStatus: Decodable, Sendable {
    let clock: FlexibleDouble?
    let displayClock: String?
    let period: FlexibleInt?
    let type: ESPNStatusType?
}

struct ESPNStatusType: Decodable, Sendable {
    let id: FlexibleString?
    let name: String?
    let state: String?
    let completed: Bool?
    let description: String?
    let detail: String?
    let shortDetail: String?
}

struct ESPNBroadcast: Decodable, Sendable {
    let market: String?
    let names: [String]?
}

struct ESPNGeoBroadcast: Decodable, Sendable {
    let type: ESPNGeoBroadcastType?
    let market: ESPNGeoBroadcastMarket?
    let media: ESPNGeoBroadcastMedia?
}

struct ESPNGeoBroadcastType: Decodable, Sendable {
    let shortName: String?
}

struct ESPNGeoBroadcastMarket: Decodable, Sendable {
    let type: String?
}

struct ESPNGeoBroadcastMedia: Decodable, Sendable {
    let shortName: String?
}

struct ESPNSituation: Decodable, Sendable {
    let down: FlexibleInt?
    let distance: FlexibleInt?
    let downDistanceText: String?
    let shortDownDistanceText: String?
    let yardLine: FlexibleInt?
    let isRedZone: Bool?
    let possession: FlexibleString?
    let balls: FlexibleInt?
    let strikes: FlexibleInt?
    let outs: FlexibleInt?
    let onFirst: Bool?
    let onSecond: Bool?
    let onThird: Bool?
    let lastPlay: ESPNLastPlay?
}

struct ESPNLastPlay: Decodable, Sendable {
    let text: String?
}

// MARK: - News DTOs

struct ESPNNewsResponse: Decodable, Sendable {
    let articles: LossyArray<ESPNArticle>?
}

struct ESPNArticle: Decodable, Sendable {
    let id: FlexibleString?
    let dataSourceIdentifier: String?
    let type: String?
    let headline: String?
    let description: String?
    let published: String?
    let lastModified: String?
    let duration: FlexibleInt?
    let links: ESPNArticleLinks?
    let images: [ESPNArticleImage]?
    let categories: [ESPNArticleCategory]?
    let video: LossyArray<ESPNVideo>?
}

struct ESPNArticleLinks: Decodable, Sendable {
    let web: ESPNLinkHref?
    let mobile: ESPNVideoMobileLinks?
    let source: ESPNVideoSourceLinks?
}

struct ESPNLinkHref: Decodable, Sendable {
    let href: String?
}

// MARK: - Video / Highlight DTOs

struct ESPNVideo: Decodable, Sendable {
    let id: FlexibleString?
    let headline: String?
    let title: String?
    let description: String?
    let caption: String?
    let thumbnail: String?
    let posterImages: ESPNVideoPosterImages?
    let duration: FlexibleInt?
    let originalPublishDate: String?
    let lastModified: String?
    let date: String?
    let links: ESPNVideoLinks?
}

struct ESPNVideoPosterImages: Decodable, Sendable {
    let defaultImage: ESPNLinkHref?
    let full: ESPNLinkHref?

    enum CodingKeys: String, CodingKey {
        case defaultImage = "default"
        case full
    }
}

struct ESPNVideoLinks: Decodable, Sendable {
    let source: ESPNVideoSourceLinks?
    let mobile: ESPNVideoMobileLinks?
}

struct ESPNVideoSourceLinks: Decodable, Sendable {
    let HLS: ESPNVideoHLSLinks?
    let HD: ESPNLinkHref?
    let full: ESPNLinkHref?
    let mezzanine: ESPNLinkHref?
    let href: String?
}

struct ESPNVideoHLSLinks: Decodable, Sendable {
    let href: String?
    let HD: ESPNLinkHref?
}

struct ESPNVideoMobileLinks: Decodable, Sendable {
    let href: String?
    let streaming: ESPNLinkHref?
    let source: ESPNLinkHref?
}

struct ESPNArticleImage: Decodable, Sendable {
    let url: String?
    let type: String?
    let width: FlexibleInt?
    let height: FlexibleInt?
}

struct ESPNArticleCategory: Decodable, Sendable {
    let type: String?
    let description: String?
    let teamId: FlexibleString?
    let team: ESPNArticleCategoryTeam?
}

struct ESPNArticleCategoryTeam: Decodable, Sendable {
    let id: FlexibleString?
    let description: String?
    let abbreviation: String?
}
