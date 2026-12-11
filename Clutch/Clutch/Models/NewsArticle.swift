import Foundation

struct NewsArticle: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let league: League
    let headline: String
    let description: String?
    let publishedAt: Date
    let articleURL: URL?
    let imageURL: URL?
    let relatedTeamAbbreviations: [String]
    let relatedTeamNames: [String]

    init(
        id: String,
        league: League,
        headline: String,
        description: String? = nil,
        publishedAt: Date,
        articleURL: URL? = nil,
        imageURL: URL? = nil,
        relatedTeamAbbreviations: [String] = [],
        relatedTeamNames: [String] = []
    ) {
        self.id = id
        self.league = league
        self.headline = headline
        self.description = description
        self.publishedAt = publishedAt
        self.articleURL = articleURL
        self.imageURL = imageURL
        self.relatedTeamAbbreviations = relatedTeamAbbreviations
        self.relatedTeamNames = relatedTeamNames
    }
}
