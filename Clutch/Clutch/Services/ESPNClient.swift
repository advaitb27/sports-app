import Foundation

enum ESPNClientError: Error, LocalizedError, Sendable {
    case invalidResponse
    case httpError(statusCode: Int)
    case decodingError(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Received an invalid response from ESPN."
        case .httpError(let statusCode):
            return "ESPN returned HTTP status \(statusCode)."
        case .decodingError(let message):
            return "Failed to decode ESPN payload: \(message)"
        }
    }
}

struct ScoreboardBatchResult: Sendable {
    let gamesByLeague: [League: [Game]]
    let highlights: [HighlightClip]
    let succeededLeagues: Set<League>
    let failedLeagues: [League: String]

    init(
        gamesByLeague: [League: [Game]],
        highlights: [HighlightClip] = [],
        succeededLeagues: Set<League>,
        failedLeagues: [League: String]
    ) {
        self.gamesByLeague = gamesByLeague
        self.highlights = highlights
        self.succeededLeagues = succeededLeagues
        self.failedLeagues = failedLeagues
    }

    var allGames: [Game] {
        League.allCases.flatMap { gamesByLeague[$0] ?? [] }
    }
}

struct NewsBatchResult: Sendable {
    let articles: [NewsArticle]
    let highlights: [HighlightClip]
    let succeededLeagues: Set<League>
    let failedLeagues: [League: String]

    init(
        articles: [NewsArticle],
        highlights: [HighlightClip] = [],
        succeededLeagues: Set<League>,
        failedLeagues: [League: String]
    ) {
        self.articles = articles
        self.highlights = highlights
        self.succeededLeagues = succeededLeagues
        self.failedLeagues = failedLeagues
    }
}

struct HighlightsBatchResult: Sendable {
    let highlights: [HighlightClip]
    let succeededLeagues: Set<League>
    let failedLeagues: [League: String]
}

actor ESPNClient {
    private let session: URLSession
    private let requestTimeout: TimeInterval

    init(session: URLSession = .shared, requestTimeout: TimeInterval = 15) {
        self.session = session
        self.requestTimeout = requestTimeout
    }

    func fetchScoreboard(league: League) async throws -> [Game] {
        let data = try await fetchData(from: league.scoreboardURL)
        return try Self.decodeScoreboard(data: data, league: league)
    }

    func fetchScoreboardWithHighlights(league: League) async throws -> (games: [Game], highlights: [HighlightClip]) {
        let data = try await fetchData(from: league.scoreboardURL)
        return try Self.decodeScoreboardAndHighlights(data: data, league: league)
    }

    func fetchAllScoreboards() async -> [Game] {
        let result = await fetchAllScoreboardsWithStatus()
        return result.allGames
    }

    func fetchAllScoreboardsWithStatus() async -> ScoreboardBatchResult {
        await withTaskGroup(of: (League, Result<(games: [Game], highlights: [HighlightClip]), Error>).self) { group in
            for league in League.allCases {
                group.addTask {
                    do {
                        let decoded = try await self.fetchScoreboardWithHighlights(league: league)
                        return (league, .success(decoded))
                    } catch {
                        return (league, .failure(error))
                    }
                }
            }

            var gamesByLeague: [League: [Game]] = [:]
            var combinedHighlights: [HighlightClip] = []
            var succeeded: Set<League> = []
            var failed: [League: String] = [:]

            for await (league, outcome) in group {
                switch outcome {
                case .success(let payload):
                    gamesByLeague[league] = payload.games
                    combinedHighlights.append(contentsOf: payload.highlights)
                    succeeded.insert(league)
                case .failure(let error):
                    failed[league] = error.localizedDescription
                }
            }

            return ScoreboardBatchResult(
                gamesByLeague: gamesByLeague,
                highlights: Self.mergeAndDeduplicateHighlights(combinedHighlights),
                succeededLeagues: succeeded,
                failedLeagues: failed
            )
        }
    }

    func fetchNews(league: League) async throws -> [NewsArticle] {
        let data = try await fetchData(from: league.newsURL)
        return try Self.decodeNews(data: data, league: league)
    }

    func fetchNewsWithHighlights(league: League) async throws -> (articles: [NewsArticle], highlights: [HighlightClip]) {
        let data = try await fetchData(from: league.newsURL)
        return try Self.decodeNewsAndHighlights(data: data, league: league)
    }

    func fetchAllNews() async -> [NewsArticle] {
        let result = await fetchAllNewsWithStatus()
        return result.articles
    }

    func fetchAllNewsWithStatus() async -> NewsBatchResult {
        await withTaskGroup(of: (League, Result<(articles: [NewsArticle], highlights: [HighlightClip]), Error>).self) { group in
            for league in League.allCases {
                group.addTask {
                    do {
                        let decoded = try await self.fetchNewsWithHighlights(league: league)
                        return (league, .success(decoded))
                    } catch {
                        return (league, .failure(error))
                    }
                }
            }

            var combinedArticles: [NewsArticle] = []
            var combinedHighlights: [HighlightClip] = []
            var succeeded: Set<League> = []
            var failed: [League: String] = [:]

            for await (league, outcome) in group {
                switch outcome {
                case .success(let payload):
                    combinedArticles.append(contentsOf: payload.articles)
                    combinedHighlights.append(contentsOf: payload.highlights)
                    succeeded.insert(league)
                case .failure(let error):
                    failed[league] = error.localizedDescription
                }
            }

            return NewsBatchResult(
                articles: Self.mergeAndDeduplicateNews(combinedArticles),
                highlights: Self.mergeAndDeduplicateHighlights(combinedHighlights),
                succeededLeagues: succeeded,
                failedLeagues: failed
            )
        }
    }

    func fetchAllHighlightsWithStatus() async -> HighlightsBatchResult {
        async let scoreboards = fetchAllScoreboardsWithStatus()
        async let news = fetchAllNewsWithStatus()
        let (scoreboardResult, newsResult) = await (scoreboards, news)

        let merged = Self.mergeAndDeduplicateHighlights(scoreboardResult.highlights + newsResult.highlights)
        let succeeded = scoreboardResult.succeededLeagues.union(newsResult.succeededLeagues)
        var failed: [League: String] = [:]
        for league in League.allCases where !succeeded.contains(league) {
            failed[league] = scoreboardResult.failedLeagues[league]
                ?? newsResult.failedLeagues[league]
                ?? "Unable to load highlights."
        }

        return HighlightsBatchResult(
            highlights: merged,
            succeededLeagues: succeeded,
            failedLeagues: failed
        )
    }

    // MARK: - Networking Helper

    private func fetchData(from url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = requestTimeout
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ESPNClientError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw ESPNClientError.httpError(statusCode: httpResponse.statusCode)
        }
        return data
    }

    // MARK: - Pure Static Decoding & Merging

    static func decodeScoreboard(data: Data, league: League) throws -> [Game] {
        try decodeScoreboardAndHighlights(data: data, league: league).games
    }

    static func decodeScoreboardAndHighlights(data: Data, league: League) throws -> (games: [Game], highlights: [HighlightClip]) {
        let decoder = JSONDecoder()
        let response: ESPNScoreboardResponse
        do {
            response = try decoder.decode(ESPNScoreboardResponse.self, from: data)
        } catch {
            throw ESPNClientError.decodingError(error.localizedDescription)
        }

        let events = response.events?.elements ?? []
        var games: [Game] = []
        var highlights: [HighlightClip] = []
        games.reserveCapacity(events.count)

        for event in events {
            let competitions = event.competitions ?? []
            let isPostseason = (event.season?.type?.value == 3)
            let eventId = nonEmpty(event.id?.value) ?? UUID().uuidString

            for (index, competition) in competitions.enumerated() {
                guard let competitors = competition.competitors, competitors.count >= 2 else {
                    continue
                }

                let homeIndex = competitors.firstIndex(where: { $0.homeAway?.lowercased() == "home" })
                let awayIndex = competitors.firstIndex(where: { $0.homeAway?.lowercased() == "away" })
                let homeDTO: ESPNCompetitor
                let awayDTO: ESPNCompetitor
                if let h = homeIndex, let a = awayIndex, h != a {
                    homeDTO = competitors[h]
                    awayDTO = competitors[a]
                } else if let h = homeIndex {
                    homeDTO = competitors[h]
                    awayDTO = competitors[h == 0 ? 1 : 0]
                } else if let a = awayIndex {
                    awayDTO = competitors[a]
                    homeDTO = competitors[a == 0 ? 1 : 0]
                } else {
                    homeDTO = competitors[0]
                    awayDTO = competitors[1]
                }

                let competitionId = nonEmpty(competition.id?.value)
                let gameId: String
                if competitions.count > 1 {
                    if let compId = competitionId, compId != eventId {
                        gameId = compId
                    } else {
                        gameId = "\(eventId)-\(index + 1)"
                    }
                } else {
                    gameId = competitionId ?? eventId
                }

                let status = competition.status ?? event.status
                let gameState = mapGameState(status: status)
                let statusDetail = nonEmpty(status?.type?.detail)
                    ?? nonEmpty(status?.type?.description)
                    ?? defaultStatusDetail(for: gameState)
                let shortStatusDetail = nonEmpty(status?.type?.shortDetail) ?? statusDetail
                let period = status?.period?.value ?? 0
                let displayClock = status?.displayClock ?? ""
                let clockSeconds = status?.clock?.value
                let startDate = parseFlexibleISO8601(competition.date ?? event.date)
                let isOvertime = detectOvertime(
                    league: league,
                    period: period,
                    statusDetail: statusDetail,
                    shortStatusDetail: shortStatusDetail
                )

                let awayTeam = mapCompetitor(awayDTO)
                let homeTeam = mapCompetitor(homeDTO)
                let broadcasts = mapBroadcasts(
                    broadcasts: competition.broadcasts,
                    geoBroadcasts: competition.geoBroadcasts
                )
                let situation = mapSituation(
                    competition.situation,
                    league: league,
                    statusDetail: statusDetail,
                    shortStatusDetail: shortStatusDetail
                )

                let game = Game(
                    id: gameId,
                    league: league,
                    state: gameState,
                    statusDetail: statusDetail,
                    shortStatusDetail: shortStatusDetail,
                    startDate: startDate,
                    period: period,
                    displayClock: displayClock,
                    clockSeconds: clockSeconds,
                    awayTeam: awayTeam,
                    homeTeam: homeTeam,
                    broadcasts: broadcasts,
                    situation: situation,
                    isPostseason: isPostseason,
                    isOvertime: isOvertime,
                    venueName: nonEmpty(competition.venue?.fullName)
                )
                games.append(game)

                // Extract live/recent game highlight clips
                let teamAbbrs = deduplicatedStrings([awayTeam.abbreviation, homeTeam.abbreviation])
                let matchupLabel = "\(awayTeam.abbreviation) vs \(homeTeam.abbreviation)"

                for video in competition.highlights?.elements ?? [] {
                    if let clip = mapVideoHighlight(
                        video,
                        league: league,
                        fallbackDate: startDate,
                        teamAbbreviations: teamAbbrs,
                        matchupLabel: matchupLabel,
                        isFromLiveGame: game.isLive
                    ) {
                        highlights.append(clip)
                    }
                }

                for compHeadline in competition.headlines?.elements ?? [] {
                    for video in compHeadline.video?.elements ?? [] {
                        if let clip = mapVideoHighlight(
                            video,
                            league: league,
                            fallbackHeadline: nonEmpty(compHeadline.shortLinkText) ?? nonEmpty(compHeadline.description),
                            fallbackDate: startDate,
                            teamAbbreviations: teamAbbrs,
                            matchupLabel: matchupLabel,
                            isFromLiveGame: game.isLive
                        ) {
                            highlights.append(clip)
                        }
                    }
                }
            }
        }

        return (games: games, highlights: mergeAndDeduplicateHighlights(highlights))
    }

    static func decodeNews(data: Data, league: League) throws -> [NewsArticle] {
        try decodeNewsAndHighlights(data: data, league: league).articles
    }

    static func decodeNewsAndHighlights(data: Data, league: League) throws -> (articles: [NewsArticle], highlights: [HighlightClip]) {
        let decoder = JSONDecoder()
        let response: ESPNNewsResponse
        do {
            response = try decoder.decode(ESPNNewsResponse.self, from: data)
        } catch {
            throw ESPNClientError.decodingError(error.localizedDescription)
        }

        let rawArticles = response.articles?.elements ?? []
        var articles: [NewsArticle] = []
        var highlights: [HighlightClip] = []
        articles.reserveCapacity(rawArticles.count)

        for raw in rawArticles {
            guard let headline = nonEmpty(raw.headline) else {
                continue
            }

            let rawId = nonEmpty(raw.dataSourceIdentifier)
                ?? nonEmpty(raw.id?.value)
                ?? "\(league.rawValue)-\(headline.lowercased())"

            let publishedAt = parseFlexibleISO8601(raw.published ?? raw.lastModified) ?? Date(timeIntervalSince1970: 0)
            let articleURLString = nonEmpty(raw.links?.web?.href) ?? nonEmpty(raw.links?.mobile?.href)
            let articleURL = articleURLString.flatMap { URL(string: $0) }
            let imageURL = selectBestImageURL(from: raw.images)

            var teamAbbrs: [String] = []
            var teamNames: [String] = []
            var seenAbbrs: Set<String> = []
            var seenNames: Set<String> = []

            for category in raw.categories ?? [] {
                let isTeamCategory = (category.type?.lowercased() == "team") || (category.team != nil)
                guard isTeamCategory else { continue }

                if let abbr = nonEmpty(category.team?.abbreviation)?.uppercased(), seenAbbrs.insert(abbr).inserted {
                    teamAbbrs.append(abbr)
                }
                if let name = nonEmpty(category.team?.description) ?? nonEmpty(category.description) {
                    let key = name.lowercased()
                    if seenNames.insert(key).inserted {
                        teamNames.append(name)
                    }
                }
            }

            let article = NewsArticle(
                id: rawId,
                league: league,
                headline: headline,
                description: nonEmpty(raw.description),
                publishedAt: publishedAt,
                articleURL: articleURL,
                imageURL: imageURL,
                relatedTeamAbbreviations: teamAbbrs,
                relatedTeamNames: teamNames
            )
            articles.append(article)

            let matchupLabel: String? = teamAbbrs.count >= 2 ? "\(teamAbbrs[0]) vs \(teamAbbrs[1])" : nil

            // 1. Embedded video clips on the article
            for video in raw.video?.elements ?? [] {
                if let clip = mapVideoHighlight(
                    video,
                    league: league,
                    fallbackHeadline: headline,
                    fallbackDescription: nonEmpty(raw.description),
                    fallbackThumbnail: imageURL,
                    fallbackDate: publishedAt,
                    teamAbbreviations: teamAbbrs,
                    matchupLabel: matchupLabel,
                    isFromLiveGame: false
                ) {
                    highlights.append(clip)
                }
            }

            // 2. Standalone Media article carrying direct video stream links
            if let directVideoURL = extractDirectVideoURL(
                source: raw.links?.source,
                mobile: raw.links?.mobile
            ) {
                let clip = HighlightClip(
                    id: "media-\(rawId)",
                    league: league,
                    headline: headline,
                    description: nonEmpty(raw.description),
                    thumbnailURL: imageURL,
                    videoURL: directVideoURL,
                    durationSeconds: raw.duration?.value ?? 0,
                    publishedAt: publishedAt,
                    teamAbbreviations: teamAbbrs,
                    matchupLabel: matchupLabel,
                    isFromLiveGame: false
                )
                highlights.append(clip)
            }
        }

        return (
            articles: mergeAndDeduplicateNews(articles),
            highlights: mergeAndDeduplicateHighlights(highlights)
        )
    }

    static func mergeAndDeduplicateHighlights(_ clips: [HighlightClip]) -> [HighlightClip] {
        var mergedByKey: [String: HighlightClip] = [:]
        var keyOrder: [String] = []

        for clip in clips {
            let key = highlightDeduplicationKey(for: clip)
            if let existing = mergedByKey[key] {
                let combinedAbbrs = deduplicatedStrings(existing.teamAbbreviations + clip.teamAbbreviations)
                let preferredDate: Date?
                switch (existing.publishedAt, clip.publishedAt) {
                case (let lhs?, let rhs?): preferredDate = max(lhs, rhs)
                case (let lhs?, nil): preferredDate = lhs
                case (nil, let rhs?): preferredDate = rhs
                case (nil, nil): preferredDate = nil
                }

                mergedByKey[key] = HighlightClip(
                    id: existing.id,
                    league: existing.league,
                    headline: existing.headline,
                    description: existing.description ?? clip.description,
                    thumbnailURL: existing.thumbnailURL ?? clip.thumbnailURL,
                    videoURL: existing.videoURL,
                    durationSeconds: max(existing.durationSeconds, clip.durationSeconds),
                    publishedAt: preferredDate,
                    teamAbbreviations: combinedAbbrs,
                    matchupLabel: existing.matchupLabel ?? clip.matchupLabel,
                    isFromLiveGame: existing.isFromLiveGame || clip.isFromLiveGame
                )
            } else {
                mergedByKey[key] = clip
                keyOrder.append(key)
            }
        }

        let unique = keyOrder.compactMap { mergedByKey[$0] }
        return unique.sorted { lhs, rhs in
            if lhs.isFromLiveGame != rhs.isFromLiveGame {
                return lhs.isFromLiveGame && !rhs.isFromLiveGame
            }
            let lhsDate = lhs.publishedAt ?? .distantPast
            let rhsDate = rhs.publishedAt ?? .distantPast
            if lhsDate != rhsDate {
                return lhsDate > rhsDate
            }
            return lhs.id < rhs.id
        }
    }

    static func mergeAndDeduplicateNews(_ articles: [NewsArticle]) -> [NewsArticle] {
        var mergedByKey: [String: NewsArticle] = [:]
        var keyOrder: [String] = []

        for article in articles {
            let key = deduplicationKey(for: article)
            if let existing = mergedByKey[key] {
                let combinedAbbrs = deduplicatedStrings(existing.relatedTeamAbbreviations + article.relatedTeamAbbreviations)
                let combinedNames = deduplicatedStrings(existing.relatedTeamNames + article.relatedTeamNames)
                let preferredDate = max(existing.publishedAt, article.publishedAt)
                let preferredDescription = existing.description ?? article.description
                let preferredImage = existing.imageURL ?? article.imageURL
                let preferredURL = existing.articleURL ?? article.articleURL

                mergedByKey[key] = NewsArticle(
                    id: existing.id,
                    league: existing.league,
                    headline: existing.headline,
                    description: preferredDescription,
                    publishedAt: preferredDate,
                    articleURL: preferredURL,
                    imageURL: preferredImage,
                    relatedTeamAbbreviations: combinedAbbrs,
                    relatedTeamNames: combinedNames
                )
            } else {
                mergedByKey[key] = article
                keyOrder.append(key)
            }
        }

        let unique = keyOrder.compactMap { mergedByKey[$0] }
        return unique.sorted { lhs, rhs in
            if lhs.publishedAt != rhs.publishedAt {
                return lhs.publishedAt > rhs.publishedAt
            }
            return lhs.id < rhs.id
        }
    }

    // MARK: - Private Mapping Helpers

    private static func mapCompetitor(_ dto: ESPNCompetitor) -> GameCompetitor {
        let team = dto.team
        let id = nonEmpty(dto.id?.value) ?? nonEmpty(team?.id?.value) ?? UUID().uuidString
        let abbreviation = nonEmpty(team?.abbreviation)?.uppercased() ?? "TBD"
        let displayName = nonEmpty(team?.displayName)
            ?? nonEmpty(team?.name)
            ?? abbreviation
        let shortDisplayName = nonEmpty(team?.shortDisplayName)
            ?? nonEmpty(team?.name)
            ?? displayName

        let parsedScore = Int(dto.score?.value.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") ?? 0

        let rawRank = dto.curatedRank?.current?.value
        let rank: Int?
        if let value = rawRank, value > 0, value < 99 {
            rank = value
        } else {
            rank = nil
        }

        let logoString = nonEmpty(team?.logo) ?? nonEmpty(team?.logos?.first?.href)
        let logoURL = logoString.flatMap { URL(string: $0) }
        let colorHex = normalizeHexColor(team?.color)

        let overallRecord = dto.records?.first(where: { $0.type?.lowercased() == "total" || $0.name?.lowercased() == "overall" })
            ?? dto.records?.first
        let record = nonEmpty(overallRecord?.summary)

        return GameCompetitor(
            id: id,
            abbreviation: abbreviation,
            displayName: displayName,
            shortDisplayName: shortDisplayName,
            score: parsedScore,
            rank: rank,
            logoURL: logoURL,
            colorHex: colorHex,
            record: record,
            isWinner: dto.winner
        )
    }

    private static func mapGameState(status: ESPNStatus?) -> GameState {
        let typeName = (status?.type?.name ?? "").uppercased()
        let rawState = (status?.type?.state ?? "").lowercased()
        let detailLower = (status?.type?.detail ?? "").lowercased()
        let descLower = (status?.type?.description ?? "").lowercased()

        if typeName.contains("POSTPONED") || typeName.contains("CANCELED") || typeName.contains("CANCELLED") {
            return .postponed
        }

        if rawState == "post" || status?.type?.completed == true {
            return .final
        }

        if typeName.contains("DELAY") || typeName.contains("SUSPENDED")
            || detailLower.contains("delay") || descLower.contains("delay")
            || detailLower.contains("suspended") || descLower.contains("suspended") {
            return .delayed
        }

        switch rawState {
        case "in":
            return .live
        case "pre":
            return .pre
        default:
            return .pre
        }
    }

    private static func defaultStatusDetail(for state: GameState) -> String {
        switch state {
        case .pre: return "Scheduled"
        case .live: return "In Progress"
        case .final: return "Final"
        case .delayed: return "Delayed"
        case .postponed: return "Postponed"
        }
    }

    private static func detectOvertime(
        league: League,
        period: Int,
        statusDetail: String,
        shortStatusDetail: String
    ) -> Bool {
        switch league {
        case .nba, .nfl, .cfb:
            if period > 4 {
                return true
            }
            return containsOvertimeToken(statusDetail) || containsOvertimeToken(shortStatusDetail)
        case .mlb:
            if period > 9 {
                return true
            }
            let combined = "\(statusDetail) \(shortStatusDetail)".lowercased()
            return combined.contains("extra")
        }
    }

    private static func containsOvertimeToken(_ text: String) -> Bool {
        let upper = text.uppercased()
        let tokens = upper.components(separatedBy: CharacterSet.alphanumerics.inverted)
        return tokens.contains { token in
            token == "OT" || token == "OVERTIME" || (token.hasSuffix("OT") && token.dropLast(2).allSatisfy(\.isNumber))
        }
    }

    private static func mapBroadcasts(
        broadcasts: [ESPNBroadcast]?,
        geoBroadcasts: [ESPNGeoBroadcast]?
    ) -> [BroadcastInfo] {
        var result: [BroadcastInfo] = []
        var seenNetworks: Set<String> = []

        for item in geoBroadcasts ?? [] {
            guard let network = nonEmpty(item.media?.shortName) else { continue }
            let key = network.lowercased()
            if seenNetworks.insert(key).inserted {
                result.append(
                    BroadcastInfo(
                        network: network,
                        market: nonEmpty(item.market?.type),
                        type: nonEmpty(item.type?.shortName)
                    )
                )
            }
        }

        for item in broadcasts ?? [] {
            for rawName in item.names ?? [] {
                guard let network = nonEmpty(rawName) else { continue }
                let key = network.lowercased()
                if seenNetworks.insert(key).inserted {
                    result.append(
                        BroadcastInfo(
                            network: network,
                            market: nonEmpty(item.market),
                            type: nil
                        )
                    )
                }
            }
        }

        return result
    }

    private static func mapSituation(
        _ dto: ESPNSituation?,
        league: League,
        statusDetail: String,
        shortStatusDetail: String
    ) -> GameSituation? {
        let inningHalf = league == .mlb
            ? parseInningHalf(shortStatusDetail: shortStatusDetail, statusDetail: statusDetail)
            : nil

        guard let dto else {
            if let inningHalf {
                return GameSituation(inningHalf: inningHalf)
            }
            return nil
        }

        let downDistanceText = nonEmpty(dto.shortDownDistanceText) ?? nonEmpty(dto.downDistanceText)
        let lastPlayText = nonEmpty(dto.lastPlay?.text)
        let possessionId = nonEmpty(dto.possession?.value)

        let down = dto.down?.value
        let distance = dto.distance?.value
        let yardLine = dto.yardLine?.value
        let balls = dto.balls?.value
        let strikes = dto.strikes?.value
        let outs = dto.outs?.value

        let hasAnyData = down != nil
            || distance != nil
            || downDistanceText != nil
            || yardLine != nil
            || dto.isRedZone == true
            || possessionId != nil
            || balls != nil
            || strikes != nil
            || outs != nil
            || dto.onFirst == true
            || dto.onSecond == true
            || dto.onThird == true
            || inningHalf != nil
            || lastPlayText != nil

        guard hasAnyData else { return nil }

        return GameSituation(
            down: down,
            distance: distance,
            downDistanceText: downDistanceText,
            yardLine: yardLine,
            isRedZone: dto.isRedZone ?? false,
            possessionTeamId: possessionId,
            balls: balls,
            strikes: strikes,
            outs: outs,
            onFirst: dto.onFirst ?? false,
            onSecond: dto.onSecond ?? false,
            onThird: dto.onThird ?? false,
            inningHalf: inningHalf,
            lastPlayText: lastPlayText
        )
    }

    private static func parseInningHalf(shortStatusDetail: String, statusDetail: String) -> InningHalf? {
        let candidates = [shortStatusDetail, statusDetail]
        for candidate in candidates {
            let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if trimmed.hasPrefix("top ") || trimmed == "top" {
                return .top
            }
            if trimmed.hasPrefix("bot ") || trimmed.hasPrefix("bottom ") || trimmed == "bot" || trimmed == "bottom" {
                return .bottom
            }
            if trimmed.hasPrefix("mid ") || trimmed.hasPrefix("middle ") || trimmed == "mid" || trimmed == "middle" {
                return .middle
            }
            if trimmed.hasPrefix("end ") || trimmed == "end" {
                return .end
            }
        }
        return nil
    }

    private static func selectBestImageURL(from images: [ESPNArticleImage]?) -> URL? {
        guard let images, !images.isEmpty else { return nil }
        let sorted = images.sorted { ($0.width?.value ?? 0) > ($1.width?.value ?? 0) }
        for image in sorted {
            if let urlString = nonEmpty(image.url), let url = URL(string: urlString) {
                return url
            }
        }
        return nil
    }

    private static func deduplicationKey(for article: NewsArticle) -> String {
        if let urlString = article.articleURL?.absoluteString.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
           !urlString.isEmpty {
            return "url:\(urlString)"
        }
        let normalizedHeadline = article.headline.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !normalizedHeadline.isEmpty {
            return "headline:\(normalizedHeadline)"
        }
        return "id:\(article.id)"
    }

    private static func deduplicatedStrings(_ values: [String]) -> [String] {
        var result: [String] = []
        var seen: Set<String> = []
        for value in values {
            let key = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty else { continue }
            if seen.insert(key).inserted {
                result.append(value)
            }
        }
        return result
    }

    private static func mapVideoHighlight(
        _ video: ESPNVideo,
        league: League,
        fallbackHeadline: String? = nil,
        fallbackDescription: String? = nil,
        fallbackThumbnail: URL? = nil,
        fallbackDate: Date? = nil,
        teamAbbreviations: [String],
        matchupLabel: String?,
        isFromLiveGame: Bool
    ) -> HighlightClip? {
        guard let videoURL = extractDirectVideoURL(
            source: video.links?.source,
            mobile: video.links?.mobile
        ) else {
            return nil
        }

        let headline = nonEmpty(video.headline)
            ?? nonEmpty(video.title)
            ?? nonEmpty(fallbackHeadline)
            ?? matchupLabel
            ?? "\(league.displayName) Highlight"

        let description = nonEmpty(video.description)
            ?? nonEmpty(video.caption)
            ?? nonEmpty(fallbackDescription)

        let thumbnailURL = upgradeToHTTPSURL(video.thumbnail)
            ?? upgradeToHTTPSURL(video.posterImages?.defaultImage?.href)
            ?? upgradeToHTTPSURL(video.posterImages?.full?.href)
            ?? fallbackThumbnail

        let publishedAt = parseFlexibleISO8601(
            video.originalPublishDate ?? video.lastModified ?? video.date
        ) ?? fallbackDate

        let clipId = nonEmpty(video.id?.value)
            ?? "\(league.rawValue)-clip-\(videoURL.absoluteString.lowercased())"

        return HighlightClip(
            id: clipId,
            league: league,
            headline: headline,
            description: description,
            thumbnailURL: thumbnailURL,
            videoURL: videoURL,
            durationSeconds: video.duration?.value ?? 0,
            publishedAt: publishedAt,
            teamAbbreviations: teamAbbreviations,
            matchupLabel: matchupLabel,
            isFromLiveGame: isFromLiveGame
        )
    }

    private static func extractDirectVideoURL(
        source: ESPNVideoSourceLinks?,
        mobile: ESPNVideoMobileLinks?
    ) -> URL? {
        let prioritizedCandidates: [String?] = [
            source?.HLS?.HD?.href,
            source?.HLS?.href,
            source?.HD?.href,
            source?.full?.href,
            source?.mezzanine?.href,
            mobile?.streaming?.href,
            mobile?.source?.href
        ]

        for candidate in prioritizedCandidates {
            if let url = validatedDirectVideoURL(candidate, requireVideoExtension: false) {
                return url
            }
        }

        if let fallbackSourceURL = validatedDirectVideoURL(source?.href, requireVideoExtension: true) {
            return fallbackSourceURL
        }

        return nil
    }

    private static func validatedDirectVideoURL(_ raw: String?, requireVideoExtension: Bool) -> URL? {
        guard let url = upgradeToHTTPSURL(raw) else { return nil }
        let ext = url.pathExtension.lowercased()
        if ext == "html" || ext == "htm" {
            return nil
        }

        let isVideoExtension = (ext == "m3u8" || ext == "mp4" || ext == "mov" || ext == "m4v")
        if requireVideoExtension && !isVideoExtension {
            return nil
        }

        let host = (url.host ?? "").lowercased()
        if (host == "espn.com" || host == "www.espn.com") && !isVideoExtension {
            return nil
        }

        return url
    }

    private static func upgradeToHTTPSURL(_ raw: String?) -> URL? {
        guard var trimmed = nonEmpty(raw) else { return nil }
        if trimmed.lowercased().hasPrefix("http://") {
            trimmed = "https://" + trimmed.dropFirst("http://".count)
        }
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "https",
              let host = url.host,
              !host.isEmpty else {
            return nil
        }
        return url
    }

    private static func highlightDeduplicationKey(for clip: HighlightClip) -> String {
        let normalizedURL = clip.videoURL.absoluteString.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !normalizedURL.isEmpty {
            return "url:\(normalizedURL)"
        }
        return "id:\(clip.id)"
    }

    private static func normalizeHexColor(_ raw: String?) -> String? {
        guard let trimmed = nonEmpty(raw) else { return nil }
        if trimmed.hasPrefix("#") {
            return trimmed
        }
        return "#\(trimmed)"
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    static func parseFlexibleISO8601(_ raw: String?) -> Date? {
        guard var value = nonEmpty(raw) else { return nil }

        // ESPN scoreboards frequently omit seconds, e.g. "2025-11-02T18:00Z"
        if value.hasSuffix("Z"),
           let tIndex = value.firstIndex(of: "T") {
            let timePart = value[value.index(after: tIndex)..<value.index(before: value.endIndex)]
            let colonCount = timePart.filter { $0 == ":" }.count
            if colonCount == 1 {
                value.insert(contentsOf: ":00", at: value.index(before: value.endIndex))
            }
        }

        if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(value) {
            return date
        }
        if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: false).parse(value) {
            return date
        }

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: value) {
            return date
        }

        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: value)
    }
}
