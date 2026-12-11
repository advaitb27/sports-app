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
    var selectedLeague: League? = nil

    var isLoadingScores: Bool = false
    var isLoadingNews: Bool = false
    var lastScoresUpdated: Date? = nil
    var lastNewsUpdated: Date? = nil
    var scoresErrorMessage: String? = nil
    var newsErrorMessage: String? = nil

    // MARK: - Polling Tasks
    private var scoresPollingTask: Task<Void, Never>?
    private var newsPollingTask: Task<Void, Never>?

    private let scoresRefreshInterval: Duration = .seconds(15)
    private let newsRefreshInterval: Duration = .seconds(60)
    private let favoriteNewsRecencyBoost: TimeInterval = 10_800 // 3 hours
    private let favoriteNewsBoostWindow: TimeInterval = 86_400 // 24 hours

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
            allGames = DemoDataProvider.mockGames()
            lastScoresUpdated = Date()
            scoresErrorMessage = nil
            return
        }

        let result = await espnClient.fetchAllScoreboardsWithStatus()
        // If Demo Mode was toggled on while the network request was in flight, do not overwrite demo data.
        guard !favoritesStore.isDemoMode else { return }

        if result.succeededLeagues.isEmpty {
            scoresErrorMessage = allGames.isEmpty
                ? "Unable to reach ESPN. Check your connection."
                : "Offline — showing last updated scores."
            return
        }

        if result.failedLeagues.isEmpty {
            allGames = result.allGames
        } else {
            let preservedFailedGames = allGames.filter { result.failedLeagues[$0.league] != nil }
            allGames = result.allGames + preservedFailedGames
        }

        lastScoresUpdated = Date()
        scoresErrorMessage = nil
    }

    func refreshNews(force: Bool = false) async {
        if !force, isLoadingNews { return }
        isLoadingNews = true
        defer { isLoadingNews = false }

        if favoritesStore.isDemoMode {
            newsArticles = DemoDataProvider.mockNews()
            lastNewsUpdated = Date()
            newsErrorMessage = nil
            return
        }

        let result = await espnClient.fetchAllNewsWithStatus()
        guard !favoritesStore.isDemoMode else { return }

        if result.succeededLeagues.isEmpty {
            newsErrorMessage = newsArticles.isEmpty
                ? "Unable to load breaking news right now."
                : "Offline — showing cached headlines."
            return
        }

        if result.failedLeagues.isEmpty {
            newsArticles = result.articles
        } else {
            let preservedFailedNews = newsArticles.filter { result.failedLeagues[$0.league] != nil }
            newsArticles = ESPNClient.mergeAndDeduplicateNews(result.articles + preservedFailedNews)
        }

        lastNewsUpdated = Date()
        newsErrorMessage = nil
    }

    func onDemoModeChanged() {
        if favoritesStore.isDemoMode {
            allGames = DemoDataProvider.mockGames()
            newsArticles = DemoDataProvider.mockNews()
            lastScoresUpdated = Date()
            lastNewsUpdated = Date()
            scoresErrorMessage = nil
            newsErrorMessage = nil
        } else {
            allGames = []
            newsArticles = []
            scoresErrorMessage = nil
            newsErrorMessage = nil
            Task { [weak self] in
                guard let self else { return }
                async let scoresTask: Void = self.refreshScores(force: true)
                async let newsTask: Void = self.refreshNews(force: true)
                _ = await (scoresTask, newsTask)
            }
        }
    }

    // MARK: - Private Helpers

    private func effectiveNewsSortDate(for article: NewsArticle, boostCutoff: Date) -> Date {
        guard article.publishedAt >= boostCutoff,
              favoritesStore.mentionsFavoriteTeam(article) else {
            return article.publishedAt
        }
        return article.publishedAt.addingTimeInterval(favoriteNewsRecencyBoost)
    }
}
