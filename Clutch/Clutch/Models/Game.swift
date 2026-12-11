import Foundation

enum GameState: String, Codable, Hashable, Sendable {
    case pre
    case live
    case final
    case delayed
    case postponed
}

enum InningHalf: String, Codable, Hashable, Sendable {
    case top
    case bottom
    case middle
    case end
}

struct BroadcastInfo: Hashable, Codable, Sendable {
    let network: String
    let market: String?
    let type: String?

    init(network: String, market: String? = nil, type: String? = nil) {
        self.network = network
        self.market = market
        self.type = type
    }
}

struct GameCompetitor: Hashable, Codable, Sendable {
    let id: String
    let abbreviation: String
    let displayName: String
    let shortDisplayName: String
    let score: Int
    let rank: Int?
    let logoURL: URL?
    let colorHex: String?
    let record: String?
    let isWinner: Bool?

    init(
        id: String,
        abbreviation: String,
        displayName: String,
        shortDisplayName: String,
        score: Int,
        rank: Int? = nil,
        logoURL: URL? = nil,
        colorHex: String? = nil,
        record: String? = nil,
        isWinner: Bool? = nil
    ) {
        self.id = id
        self.abbreviation = abbreviation
        self.displayName = displayName
        self.shortDisplayName = shortDisplayName
        self.score = score
        self.rank = rank
        self.logoURL = logoURL
        self.colorHex = colorHex
        self.record = record
        self.isWinner = isWinner
    }
}

struct GameSituation: Hashable, Codable, Sendable {
    let down: Int?
    let distance: Int?
    let downDistanceText: String?
    let yardLine: Int?
    let isRedZone: Bool
    let possessionTeamId: String?
    let balls: Int?
    let strikes: Int?
    let outs: Int?
    let onFirst: Bool
    let onSecond: Bool
    let onThird: Bool
    let inningHalf: InningHalf?
    let lastPlayText: String?

    init(
        down: Int? = nil,
        distance: Int? = nil,
        downDistanceText: String? = nil,
        yardLine: Int? = nil,
        isRedZone: Bool = false,
        possessionTeamId: String? = nil,
        balls: Int? = nil,
        strikes: Int? = nil,
        outs: Int? = nil,
        onFirst: Bool = false,
        onSecond: Bool = false,
        onThird: Bool = false,
        inningHalf: InningHalf? = nil,
        lastPlayText: String? = nil
    ) {
        self.down = down
        self.distance = distance
        self.downDistanceText = downDistanceText
        self.yardLine = yardLine
        self.isRedZone = isRedZone
        self.possessionTeamId = possessionTeamId
        self.balls = balls
        self.strikes = strikes
        self.outs = outs
        self.onFirst = onFirst
        self.onSecond = onSecond
        self.onThird = onThird
        self.inningHalf = inningHalf
        self.lastPlayText = lastPlayText
    }
}

struct Game: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let league: League
    let state: GameState
    let statusDetail: String
    let shortStatusDetail: String
    let startDate: Date?
    let period: Int
    let displayClock: String
    let clockSeconds: Double?
    let awayTeam: GameCompetitor
    let homeTeam: GameCompetitor
    let broadcasts: [BroadcastInfo]
    let situation: GameSituation?
    let isPostseason: Bool
    let isOvertime: Bool
    let venueName: String?

    init(
        id: String,
        league: League,
        state: GameState,
        statusDetail: String,
        shortStatusDetail: String,
        startDate: Date? = nil,
        period: Int = 0,
        displayClock: String = "",
        clockSeconds: Double? = nil,
        awayTeam: GameCompetitor,
        homeTeam: GameCompetitor,
        broadcasts: [BroadcastInfo] = [],
        situation: GameSituation? = nil,
        isPostseason: Bool = false,
        isOvertime: Bool = false,
        venueName: String? = nil
    ) {
        self.id = id
        self.league = league
        self.state = state
        self.statusDetail = statusDetail
        self.shortStatusDetail = shortStatusDetail
        self.startDate = startDate
        self.period = period
        self.displayClock = displayClock
        self.clockSeconds = clockSeconds
        self.awayTeam = awayTeam
        self.homeTeam = homeTeam
        self.broadcasts = broadcasts
        self.situation = situation
        self.isPostseason = isPostseason
        self.isOvertime = isOvertime
        self.venueName = venueName
    }

    var scoreDifferential: Int {
        abs(homeTeam.score - awayTeam.score)
    }

    var isLive: Bool {
        state == .live || state == .delayed
    }
}
