import Foundation
import Observation

@MainActor
@Observable
final class FavoritesStore {
    private enum Keys {
        static let favoriteTeamIDs = "clutch.favoriteTeamIDs"
        static let hasCompletedOnboarding = "clutch.hasCompletedOnboarding"
        static let isDemoMode = "clutch.isDemoMode"
    }

    private let userDefaults: UserDefaults

    var favoriteTeamIDs: Set<String> {
        didSet {
            persistFavorites()
        }
    }

    var hasCompletedOnboarding: Bool {
        didSet {
            userDefaults.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding)
        }
    }

    var isDemoMode: Bool {
        didSet {
            userDefaults.set(isDemoMode, forKey: Keys.isDemoMode)
        }
    }

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        let savedIDs = userDefaults.stringArray(forKey: Keys.favoriteTeamIDs) ?? []
        self.favoriteTeamIDs = Set(savedIDs)
        self.hasCompletedOnboarding = userDefaults.bool(forKey: Keys.hasCompletedOnboarding)
        self.isDemoMode = userDefaults.bool(forKey: Keys.isDemoMode)
    }

    func isFavorite(teamId: String) -> Bool {
        favoriteTeamIDs.contains(teamId)
    }

    func toggle(team: Team) {
        if favoriteTeamIDs.contains(team.id) {
            favoriteTeamIDs.remove(team.id)
        } else {
            favoriteTeamIDs.insert(team.id)
        }
    }

    func favoriteTeams(for league: League) -> [Team] {
        TeamDirectory.teams(for: league).filter { favoriteTeamIDs.contains($0.id) }
    }

    func favoriteCount(for league: League) -> Int {
        favoriteTeams(for: league).count
    }

    func isFavoriteGame(_ game: Game) -> Bool {
        isFavoriteCompetitor(game.awayTeam, league: game.league)
            || isFavoriteCompetitor(game.homeTeam, league: game.league)
    }

    func isFavoriteCompetitor(_ competitor: GameCompetitor, league: League) -> Bool {
        let canonicalID = "\(league.rawValue):\(competitor.abbreviation.trimmingCharacters(in: .whitespacesAndNewlines).uppercased())"
        if favoriteTeamIDs.contains(canonicalID) {
            return true
        }

        let leagueFavorites = favoriteTeams(for: league)
        return leagueFavorites.contains { team in
            team.matches(
                abbreviation: competitor.abbreviation,
                displayName: competitor.displayName,
                shortDisplayName: competitor.shortDisplayName
            )
        }
    }

    func mentionsFavoriteTeam(_ article: NewsArticle) -> Bool {
        let leagueFavorites = favoriteTeams(for: article.league)
        guard !leagueFavorites.isEmpty else { return false }

        let normalizedArticleAbbrs = Set(
            article.relatedTeamAbbreviations.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() }
        )
        let normalizedArticleNames = article.relatedTeamNames.map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }

        for team in leagueFavorites {
            if normalizedArticleAbbrs.contains(where: { team.matchesAbbreviation($0) }) {
                return true
            }

            let lowerName = team.name.lowercased()
            let lowerShort = team.shortName.lowercased()
            if normalizedArticleNames.contains(where: { $0 == lowerName || $0 == lowerShort }) {
                return true
            }

            if Self.containsWholePhrase(team.name, in: article.headline)
                || Self.containsWholePhrase(team.shortName, in: article.headline) {
                return true
            }

            if let description = article.description,
               Self.containsWholePhrase(team.name, in: description)
                || Self.containsWholePhrase(team.shortName, in: description) {
                return true
            }
        }

        return false
    }

    func mentionsFavoriteTeam(_ clip: HighlightClip) -> Bool {
        let leagueFavorites = favoriteTeams(for: clip.league)
        guard !leagueFavorites.isEmpty else { return false }

        let normalizedClipAbbrs = Set(
            clip.teamAbbreviations.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() }
        )

        for team in leagueFavorites {
            if normalizedClipAbbrs.contains(where: { team.matchesAbbreviation($0) }) {
                return true
            }

            if Self.containsWholePhrase(team.name, in: clip.headline)
                || Self.containsWholePhrase(team.shortName, in: clip.headline) {
                return true
            }

            if let description = clip.description,
               Self.containsWholePhrase(team.name, in: description)
                || Self.containsWholePhrase(team.shortName, in: description) {
                return true
            }
        }

        return false
    }

    func clearAll() {
        favoriteTeamIDs.removeAll()
    }

    private func persistFavorites() {
        userDefaults.set(Array(favoriteTeamIDs).sorted(), forKey: Keys.favoriteTeamIDs)
    }

    private static func containsWholePhrase(_ phrase: String, in text: String) -> Bool {
        let target = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard target.count >= 3, !text.isEmpty else { return false }

        var searchStart = text.startIndex
        while searchStart < text.endIndex,
              let range = text.range(of: target, options: [.caseInsensitive], range: searchStart..<text.endIndex) {
            let beforeOK: Bool
            if range.lowerBound == text.startIndex {
                beforeOK = true
            } else {
                let prevChar = text[text.index(before: range.lowerBound)]
                beforeOK = !prevChar.isLetter && !prevChar.isNumber
            }

            let afterOK: Bool
            if range.upperBound == text.endIndex {
                afterOK = true
            } else {
                let nextChar = text[range.upperBound]
                afterOK = !nextChar.isLetter && !nextChar.isNumber
            }

            if beforeOK && afterOK {
                return true
            }
            searchStart = range.upperBound
        }

        return false
    }
}
