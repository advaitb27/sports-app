import Foundation

struct HighlightClip: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let league: League
    let headline: String
    let description: String?
    let thumbnailURL: URL?
    let videoURL: URL
    let durationSeconds: Int
    let publishedAt: Date?
    let teamAbbreviations: [String]
    let matchupLabel: String?
    let isFromLiveGame: Bool

    init(
        id: String,
        league: League,
        headline: String,
        description: String? = nil,
        thumbnailURL: URL? = nil,
        videoURL: URL,
        durationSeconds: Int = 0,
        publishedAt: Date? = nil,
        teamAbbreviations: [String] = [],
        matchupLabel: String? = nil,
        isFromLiveGame: Bool = false
    ) {
        self.id = id
        self.league = league
        self.headline = headline
        self.description = description
        self.thumbnailURL = thumbnailURL
        self.videoURL = videoURL
        self.durationSeconds = max(0, durationSeconds)
        self.publishedAt = publishedAt
        self.teamAbbreviations = teamAbbreviations
        self.matchupLabel = matchupLabel
        self.isFromLiveGame = isFromLiveGame
    }

    var formattedDuration: String {
        let clamped = max(0, durationSeconds)
        let minutes = clamped / 60
        let seconds = clamped % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
