import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class DashboardViewModel {
    // MARK: - Dependencies
    private let favoritesStore: FavoritesStore
    private let espnClient: ESPNClient

    // MARK: - Published UI State
    var allGames: [Game] = []
    var newsArticles: [NewsArticle] = []
    var highlights: [HighlightClip] = []
    var selectedLeague: League? = nil

    var isLoadingScores: Bool = false
    var isLoadingNews: Bool = false
    var isLoadingHighlights: Bool = false
    var lastScoresUpdated: Date? = nil
    var lastNewsUpdated: Date? = nil
    var lastHighlightsUpdated: Date? = nil
    var scoresErrorMessage: String? = nil
    var newsErrorMessage: String? = nil
    var highlightsErrorMessage: String? = nil

    // MARK: - Internal Highlight Buckets
    private var scoreboardHighlights: [HighlightClip] = []
    private var newsHighlights: [HighlightClip] = []

    // MARK: - Polling Tasks
    private var scoresPollingTask: Task<Void, Never>?
    private var newsPollingTask: Task<Void, Never>?

    private let scoresRefreshInterval: Duration = .seconds(15)
    private let newsRefreshInterval: Duration = .seconds(60)
    private let favoriteNewsRecencyBoost: TimeInterval = 10_800 // 3 hours
    private let favoriteNewsBoostWindow: TimeInterval = 86_400 // 24 hours
    private let liveHighlightBoost: TimeInterval = 3_600 // 1 hour

    init(favoritesStore: FavoritesStore, espnClient: ESPNClient = ESPNClient()) {
        self.favoritesStore = favoritesStore
        self.espnClient = espnClient
    }

    // MARK: - Computed Views of Data

    var filteredGames: [Game] {
        guard let selectedLeague else { return allGames }
        return allGames.filter { $0.league == selectedLeague }
    }

    var rankedLiveGames: [RankedGame] {
        ExcitementEngine.rankLiveGames(filteredGames) { [weak self] game in
            self?.favoritesStore.isFavoriteGame(game) ?? false
        }
    }

    var upcomingGames: [RankedGame] {
        ExcitementEngine.sortUpcomingGames(filteredGames) { [weak self] game in
            self?.favoritesStore.isFavoriteGame(game) ?? false
        }
    }

    var recentFinalGames: [RankedGame] {
        ExcitementEngine.sortFinalGames(filteredGames) { [weak self] game in
            self?.favoritesStore.isFavoriteGame(game) ?? false
        }
    }

    var filteredNews: [NewsArticle] {
        let base: [NewsArticle]
        if let selectedLeague {
            base = newsArticles.filter { $0.league == selectedLeague }
        } else {
            base = newsArticles
        }

        guard !base.isEmpty else { return [] }

        let referenceDate = max(Date(), base.map(\.publishedAt).max() ?? Date())
        let boostCutoff = referenceDate.addingTimeInterval(-favoriteNewsBoostWindow)

        return base.sorted { lhs, rhs in
            let lhsEffective = effectiveNewsSortDate(for: lhs, boostCutoff: boostCutoff)
            let rhsEffective = effectiveNewsSortDate(for: rhs, boostCutoff: boostCutoff)
            if lhsEffective != rhsEffective {
                return lhsEffective > rhsEffective
            }
            if lhs.publishedAt != rhs.publishedAt {
                return lhs.publishedAt > rhs.publishedAt
            }
            return lhs.id < rhs.id
        }
    }

    var filteredHighlights: [HighlightClip] {
        let base: [HighlightClip]
        if let selectedLeague {
            base = highlights.filter { $0.league == selectedLeague }
        } else {
            base = highlights
        }

        guard !base.isEmpty else { return [] }

        let newestDate = base.compactMap(\.publishedAt).max() ?? Date()
        let referenceDate = max(Date(), newestDate)
        let boostCutoff = referenceDate.addingTimeInterval(-favoriteNewsBoostWindow)

        return base.sorted { lhs, rhs in
            let lhsEffective = effectiveHighlightSortDate(for: lhs, boostCutoff: boostCutoff)
            let rhsEffective = effectiveHighlightSortDate(for: rhs, boostCutoff: boostCutoff)
            if lhsEffective != rhsEffective {
                return lhsEffective > rhsEffective
            }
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

    var liveGameCount: Int {
        rankedLiveGames.count
    }

    // MARK: - Lifecycle & Polling

    func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            startPolling()
        case .inactive, .background:
            stopPolling()
        @unknown default:
            stopPolling()
        }
    }

    func startPolling() {
        stopPolling()

        let scoresInterval = scoresRefreshInterval
        scoresPollingTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.refreshScores()
                do {
                    try await Task.sleep(for: scoresInterval)
                } catch {
                    break
                }
            }
        }

        let newsInterval = newsRefreshInterval
        newsPollingTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                await self.refreshNews()
                do {
                    try await Task.sleep(for: newsInterval)
                } catch {
                    break
                }
            }
        }
    }

    func stopPolling() {
        scoresPollingTask?.cancel()
        scoresPollingTask = nil
        newsPollingTask?.cancel()
        newsPollingTask = nil
    }

    // MARK: - Manual & Reactive Refresh

    func refreshAll() async {
        async let scoresTask: Void = refreshScores()
        async let newsTask: Void = refreshNews()
        _ = await (scoresTask, newsTask)
    }

    func refreshScores(force: Bool = false) async {
        if !force, isLoadingScores { return }
        isLoadingScores = true
        defer { isLoadingScores = false }

        if favoritesStore.isDemoMode {
            loadDemoData()
            return
        }

        let result = await espnClient.fetchAllScoreboardsWithStatus()
        guard !favoritesStore.isDemoMode else { return }

        if result.succeededLeagues.isEmpty {
            scoresErrorMessage = allGames.isEmpty
                ? "Unable to reach ESPN. Check your connection."
                : "Offline — showing last updated scores."
            if highlights.isEmpty {
                highlightsErrorMessage = "Unable to load highlights right now."
            }
            return
        }

        if result.failedLeagues.isEmpty {
            allGames = result.allGames
            scoreboardHighlights = result.highlights
        } else {
            let preservedFailedGames = allGames.filter { result.failedLeagues[$0.league] != nil }
            allGames = result.allGames + preservedFailedGames

            let preservedFailedHighlights = scoreboardHighlights.filter { result.failedLeagues[$0.league] != nil }
            scoreboardHighlights = ESPNClient.mergeAndDeduplicateHighlights(result.highlights + preservedFailedHighlights)
        }

        rebuildHighlights()
        lastScoresUpdated = Date()
        lastHighlightsUpdated = Date()
        scoresErrorMessage = nil
        highlightsErrorMessage = nil
    }

    func refreshNews(force: Bool = false) async {
        if !force, isLoadingNews { return }
        isLoadingNews = true
        defer { isLoadingNews = false }

        if favoritesStore.isDemoMode {
            loadDemoData()
            return
        }

        let result = await espnClient.fetchAllNewsWithStatus()
        guard !favoritesStore.isDemoMode else { return }

        if result.succeededLeagues.isEmpty {
            newsErrorMessage = newsArticles.isEmpty
                ? "Unable to load breaking news right now."
                : "Offline — showing cached headlines."
            if highlights.isEmpty {
                highlightsErrorMessage = "Unable to load highlights right now."
            }
            return
        }

        if result.failedLeagues.isEmpty {
            newsArticles = result.articles
            newsHighlights = result.highlights
        } else {
            let preservedFailedNews = newsArticles.filter { result.failedLeagues[$0.league] != nil }
            newsArticles = ESPNClient.mergeAndDeduplicateNews(result.articles + preservedFailedNews)

            let preservedFailedHighlights = newsHighlights.filter { result.failedLeagues[$0.league] != nil }
            newsHighlights = ESPNClient.mergeAndDeduplicateHighlights(result.highlights + preservedFailedHighlights)
        }

        rebuildHighlights()
        lastNewsUpdated = Date()
        lastHighlightsUpdated = Date()
        newsErrorMessage = nil
        highlightsErrorMessage = nil
    }

    func refreshHighlights(force: Bool = false) async {
        if !force, isLoadingHighlights { return }
        isLoadingHighlights = true
        defer { isLoadingHighlights = false }

        if favoritesStore.isDemoMode {
            loadDemoData()
            return
        }

        async let scoresTask: Void = refreshScores(force: force)
        async let newsTask: Void = refreshNews(force: force)
        _ = await (scoresTask, newsTask)
    }

    func onDemoModeChanged() {
        if favoritesStore.isDemoMode {
            loadDemoData()
        } else {
            allGames = []
            newsArticles = []
            scoreboardHighlights = []
            newsHighlights = []
            highlights = []
            scoresErrorMessage = nil
            newsErrorMessage = nil
            highlightsErrorMessage = nil
            Task { [weak self] in
                guard let self else { return }
                async let scoresTask: Void = self.refreshScores(force: true)
                async let newsTask: Void = self.refreshNews(force: true)
                _ = await (scoresTask, newsTask)
            }
        }
    }

    // MARK: - Private Helpers

    private func loadDemoData() {
        let now = Date()
        allGames = DemoDataProvider.mockGames(referenceDate: now)
        newsArticles = DemoDataProvider.mockNews(referenceDate: now)
        let demoClips = DemoDataProvider.mockHighlights(referenceDate: now)
        scoreboardHighlights = demoClips.filter { $0.isFromLiveGame }
        newsHighlights = demoClips.filter { !$0.isFromLiveGame }
        highlights = demoClips
        lastScoresUpdated = now
        lastNewsUpdated = now
        lastHighlightsUpdated = now
        scoresErrorMessage = nil
        newsErrorMessage = nil
        highlightsErrorMessage = nil
    }

    private func rebuildHighlights() {
        highlights = ESPNClient.mergeAndDeduplicateHighlights(scoreboardHighlights + newsHighlights)
    }

    private func effectiveNewsSortDate(for article: NewsArticle, boostCutoff: Date) -> Date {
        guard article.publishedAt >= boostCutoff,
              favoritesStore.mentionsFavoriteTeam(article) else {
            return article.publishedAt
        }
        return article.publishedAt.addingTimeInterval(favoriteNewsRecencyBoost)
    }

    private func effectiveHighlightSortDate(for clip: HighlightClip, boostCutoff: Date) -> Date {
        let baseDate = clip.publishedAt ?? Date(timeIntervalSince1970: 0)
        var boost: TimeInterval = 0
        if clip.isFromLiveGame {
            boost += liveHighlightBoost
        }
        if baseDate >= boostCutoff && favoritesStore.mentionsFavoriteTeam(clip) {
            boost += favoriteNewsRecencyBoost
        }
        return baseDate.addingTimeInterval(boost)
    }
}
