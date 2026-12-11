import Foundation

enum ExcitementTier: String, Hashable, Codable, Sendable {
    case thriller
    case crunchTime
    case competitive
    case normal
}

struct ExcitementRating: Hashable, Sendable {
    let score: Double
    let tier: ExcitementTier
    let badgeText: String?
    let isFavoriteBoosted: Bool
}

struct RankedGame: Identifiable, Hashable, Sendable {
    var id: String { game.id }
    let game: Game
    let rating: ExcitementRating
    let nationalBroadcast: NationalBroadcast?
}

enum ExcitementEngine {
    private static let favoriteBoost: Double = 20.0
    private static let nationalTVBonus: Double = 6.0
    private static let postseasonBonus: Double = 12.0

    static func rate(_ game: Game, isFavorite: Bool, isNationalTV: Bool) -> ExcitementRating {
        guard game.isLive else {
            var preScore: Double = 10.0
            if isFavorite { preScore += favoriteBoost }
            if isNationalTV { preScore += nationalTVBonus }
            if game.isPostseason { preScore += postseasonBonus }
            if game.league == .cfb {
                preScore += cfbRankedMatchupBonus(game)
            }
            return ExcitementRating(
                score: preScore,
                tier: .normal,
                badgeText: nil,
                isFavoriteBoosted: isFavorite
            )
        }

        var score: Double = 30.0
        let diff = game.scoreDifferential

        // 1. Sport-aware closeness
        score += closenessScore(for: game.league, diff: diff)

        // 2. Crunch time, overtime, and situational leverage
        let leverage = leverageMetrics(for: game, diff: diff)
        score += leverage.points

        // 3. Stakes & context
        if game.isPostseason {
            score += postseasonBonus
        }
        if isNationalTV {
            score += nationalTVBonus
        }

        var isCFBUpsetAlert = false
        if game.league == .cfb {
            score += cfbRankedMatchupBonus(game)
            let upsetBonus = cfbUpsetAlertBonus(game)
            if upsetBonus > 0 {
                isCFBUpsetAlert = true
                score += upsetBonus
            }
        }

        // 4. Favorite team boost (meaningful rise without burying a buzzer-beater OT thriller)
        if isFavorite {
            score += favoriteBoost
        }

        // 5. Weather / play delay penalty so active games outrank paused games
        if game.state == .delayed {
            score -= 12.0
        }

        let clampedScore = max(0.0, score)
        let tier = tierForScore(clampedScore)
        let badge = badgeText(
            for: game,
            diff: diff,
            tier: tier,
            leverage: leverage,
            isCFBUpsetAlert: isCFBUpsetAlert
        )

        return ExcitementRating(
            score: clampedScore,
            tier: tier,
            badgeText: badge,
            isFavoriteBoosted: isFavorite
        )
    }

    static func rankLiveGames(_ games: [Game], favoriteMatcher: (Game) -> Bool) -> [RankedGame] {
        games
            .filter { $0.isLive }
            .map { game in
                let broadcast = NationalTVRouter.nationalBroadcast(for: game.broadcasts)
                let isFavorite = favoriteMatcher(game)
                let rating = rate(game, isFavorite: isFavorite, isNationalTV: broadcast != nil)
                return RankedGame(game: game, rating: rating, nationalBroadcast: broadcast)
            }
            .sorted { lhs, rhs in
                if lhs.rating.score != rhs.rating.score {
                    return lhs.rating.score > rhs.rating.score
                }
                if lhs.rating.isFavoriteBoosted != rhs.rating.isFavoriteBoosted {
                    return lhs.rating.isFavoriteBoosted && !rhs.rating.isFavoriteBoosted
                }
                let lhsNational = lhs.nationalBroadcast != nil
                let rhsNational = rhs.nationalBroadcast != nil
                if lhsNational != rhsNational {
                    return lhsNational && !rhsNational
                }
                let lhsDate = lhs.game.startDate ?? .distantFuture
                let rhsDate = rhs.game.startDate ?? .distantFuture
                if lhsDate != rhsDate {
                    return lhsDate < rhsDate
                }
                return lhs.game.id < rhs.game.id
            }
    }

    static func sortUpcomingGames(_ games: [Game], favoriteMatcher: (Game) -> Bool) -> [RankedGame] {
        games
            .filter { $0.state == .pre }
            .map { game in
                let broadcast = NationalTVRouter.nationalBroadcast(for: game.broadcasts)
                let isFavorite = favoriteMatcher(game)
                let rating = rate(game, isFavorite: isFavorite, isNationalTV: broadcast != nil)
                return RankedGame(game: game, rating: rating, nationalBroadcast: broadcast)
            }
            .sorted { lhs, rhs in
                if lhs.rating.isFavoriteBoosted != rhs.rating.isFavoriteBoosted {
                    return lhs.rating.isFavoriteBoosted && !rhs.rating.isFavoriteBoosted
                }
                let lhsDate = lhs.game.startDate ?? .distantFuture
                let rhsDate = rhs.game.startDate ?? .distantFuture
                if lhsDate != rhsDate {
                    return lhsDate < rhsDate
                }
                if lhs.rating.score != rhs.rating.score {
                    return lhs.rating.score > rhs.rating.score
                }
                return lhs.game.id < rhs.game.id
            }
    }

    static func sortFinalGames(_ games: [Game], favoriteMatcher: (Game) -> Bool) -> [RankedGame] {
        games
            .filter { $0.state == .final }
            .map { game in
                let isFavorite = favoriteMatcher(game)
                let broadcast = NationalTVRouter.nationalBroadcast(for: game.broadcasts)
                let rating = rate(game, isFavorite: isFavorite, isNationalTV: broadcast != nil)
                return RankedGame(game: game, rating: rating, nationalBroadcast: nil)
            }
            .sorted { lhs, rhs in
                if lhs.rating.isFavoriteBoosted != rhs.rating.isFavoriteBoosted {
                    return lhs.rating.isFavoriteBoosted && !rhs.rating.isFavoriteBoosted
                }
                let lhsDate = lhs.game.startDate ?? .distantPast
                let rhsDate = rhs.game.startDate ?? .distantPast
                if lhsDate != rhsDate {
                    return lhsDate > rhsDate
                }
                if lhs.game.scoreDifferential != rhs.game.scoreDifferential {
                    return lhs.game.scoreDifferential < rhs.game.scoreDifferential
                }
                return lhs.game.id < rhs.game.id
            }
    }

    // MARK: - Private Scoring Helpers

    private struct LeverageMetrics {
        let points: Double
        let isOvertime: Bool
        let isCrunchTime: Bool
        let isRedZone: Bool
        let isBasesLoaded: Bool
    }

    private static func closenessScore(for league: League, diff: Int) -> Double {
        switch league {
        case .nba:
            if diff == 0 { return 32 }
            if diff <= 3 { return 28 }
            if diff <= 5 { return 24 }
            if diff <= 10 { return 14 }
            if diff <= 15 { return 4 }
            if diff <= 20 { return -6 }
            return -18

        case .nfl, .cfb:
            if diff == 0 { return 32 }
            if diff <= 3 { return 28 }
            if diff <= 8 { return 24 }
            if diff <= 14 { return 12 }
            if diff <= 21 { return 0 }
            return -16

        case .mlb:
            if diff == 0 { return 32 }
            if diff == 1 { return 28 }
            if diff == 2 { return 22 }
            if diff <= 4 { return 10 }
            if diff <= 6 { return 0 }
            return -15
        }
    }

    private static func leverageMetrics(for game: Game, diff: Int) -> LeverageMetrics {
        switch game.league {
        case .nba:
            return nbaLeverage(for: game, diff: diff)
        case .nfl, .cfb:
            return footballLeverage(for: game, diff: diff)
        case .mlb:
            return mlbLeverage(for: game, diff: diff)
        }
    }

    private static func nbaLeverage(for game: Game, diff: Int) -> LeverageMetrics {
        let isOT = game.isOvertime || game.period >= 5
        let isClose = diff <= 10
        let isTight = diff <= 5
        let seconds = effectiveClockSeconds(for: game)

        var points: Double = 0
        var isCrunch = false

        if isOT {
            points += 35
            if game.period >= 6 {
                points += 10
            }
            if isTight, let seconds, seconds <= 120 {
                points += 10
            }
            isCrunch = true
        } else if game.period == 4 && isClose {
            if let seconds, seconds <= 120 {
                points += 28
                if isTight { points += 8 }
                isCrunch = true
            } else if let seconds, seconds <= 300 {
                points += 18
                if isTight { points += 5 }
                isCrunch = true
            } else {
                points += 8
            }
        } else if game.period == 3 && isTight {
            points += 5
        }

        return LeverageMetrics(
            points: points,
            isOvertime: isOT,
            isCrunchTime: isCrunch,
            isRedZone: false,
            isBasesLoaded: false
        )
    }

    private static func footballLeverage(for game: Game, diff: Int) -> LeverageMetrics {
        let isOT = game.isOvertime || game.period >= 5
        let isClose = diff <= 14
        let isTight = diff <= 8
        let seconds = effectiveClockSeconds(for: game)
        let isRedZone = game.situation?.isRedZone ?? false

        var points: Double = 0
        var isCrunch = false

        if isOT {
            points += 38
            if game.period >= 6 {
                points += 10
            }
            isCrunch = true
        } else if game.period == 4 && isClose {
            if let seconds, seconds <= 120 {
                points += 30
                if isTight { points += 8 }
                isCrunch = true
            } else if let seconds, seconds <= 300 {
                points += 20
                if isTight { points += 5 }
                isCrunch = true
            } else {
                points += 10
            }
        } else if game.period == 3 && isTight {
            points += 5
        }

        if isRedZone {
            if isClose {
                points += (game.period >= 4 || isOT) ? 16 : 10
            } else {
                points += 3
            }
        }

        if game.situation?.down == 4 && isClose {
            points += (game.period >= 4 || isOT) ? 10 : 6
        }

        return LeverageMetrics(
            points: points,
            isOvertime: isOT,
            isCrunchTime: isCrunch,
            isRedZone: isRedZone && isClose,
            isBasesLoaded: false
        )
    }

    private static func mlbLeverage(for game: Game, diff: Int) -> LeverageMetrics {
        let isExtraInnings = game.isOvertime || game.period >= 10
        let situation = game.situation
        let onFirst = situation?.onFirst ?? false
        let onSecond = situation?.onSecond ?? false
        let onThird = situation?.onThird ?? false

        let runnersCount = (onFirst ? 1 : 0) + (onSecond ? 1 : 0) + (onThird ? 1 : 0)
        let basesLoaded = onFirst && onSecond && onThird
        let risp = onSecond || onThird
        let tyingRunAtPlate = diff <= (runnersCount + 1)
        let isClose = diff <= 4
        let isTight = diff <= 2
        let isHighStakes = isClose || tyingRunAtPlate

        var points: Double = 0
        var isCrunch = false

        if isExtraInnings {
            points += 36
            if isTight { points += 10 }
            isCrunch = true
        } else if game.period == 9 && isHighStakes {
            points += 26
            if isTight { points += 8 }
            isCrunch = true
        } else if game.period >= 7 && isHighStakes {
            points += 14
        }

        if isHighStakes {
            if basesLoaded {
                points += 18
                if game.period >= 7 || isExtraInnings {
                    points += 8
                }
            } else if risp {
                points += 10
                if game.period >= 7 || isExtraInnings {
                    points += 5
                }
            }

            if situation?.outs == 2 && tyingRunAtPlate && (game.period >= 7 || isExtraInnings) {
                points += 10
            }

            let isWalkOffSpot = situation?.inningHalf == .bottom
                && (game.period >= 9 || isExtraInnings)
                && (diff == 0 || (game.homeTeam.score < game.awayTeam.score && tyingRunAtPlate))
            if isWalkOffSpot {
                points += 8
            }
        }

        return LeverageMetrics(
            points: points,
            isOvertime: isExtraInnings,
            isCrunchTime: isCrunch,
            isRedZone: false,
            isBasesLoaded: basesLoaded && isHighStakes
        )
    }

    private static func validRank(_ rank: Int?) -> Int? {
        guard let rank, (1...25).contains(rank) else { return nil }
        return rank
    }

    private static func cfbRankedMatchupBonus(_ game: Game) -> Double {
        let awayRank = validRank(game.awayTeam.rank)
        let homeRank = validRank(game.homeTeam.rank)

        if let away = awayRank, let home = homeRank {
            if away <= 10 && home <= 10 { return 18 }
            if away <= 10 || home <= 10 { return 14 }
            return 10
        }

        if let away = awayRank, away <= 10 { return 5 }
        if let home = homeRank, home <= 10 { return 5 }
        return 0
    }

    private static func cfbUpsetAlertBonus(_ game: Game) -> Double {
        guard game.period >= 3 || game.isOvertime else { return 0 }

        let awayRank = validRank(game.awayTeam.rank)
        let homeRank = validRank(game.homeTeam.rank)

        // Away team is the ranked favorite, home is unranked or ranked >= 5 spots lower, and home is leading or tied.
        if let away = awayRank {
            let homeIsUnderdog = homeRank.map { $0 - away >= 5 } ?? true
            if homeIsUnderdog && game.homeTeam.score >= game.awayTeam.score {
                return away <= 10 ? 20 : 14
            }
        }

        // Home team is the ranked favorite, away is unranked or ranked >= 5 spots lower, and away is leading or tied.
        if let home = homeRank {
            let awayIsUnderdog = awayRank.map { $0 - home >= 5 } ?? true
            if awayIsUnderdog && game.awayTeam.score >= game.homeTeam.score {
                return home <= 10 ? 20 : 14
            }
        }

        return 0
    }

    private static func effectiveClockSeconds(for game: Game) -> Double? {
        if let clockSeconds = game.clockSeconds {
            return clockSeconds
        }
        return parseClockSeconds(game.displayClock)
    }

    private static func parseClockSeconds(_ clock: String) -> Double? {
        let trimmed = clock.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let parts = trimmed.split(separator: ":")
        if parts.count == 2,
           let first = parts.first,
           let second = parts.dropFirst().first,
           let minutes = Double(first),
           let seconds = Double(second) {
            return (minutes * 60.0) + seconds
        }
        if parts.count == 1,
           let first = parts.first,
           let seconds = Double(first) {
            return seconds
        }
        return nil
    }

    private static func tierForScore(_ score: Double) -> ExcitementTier {
        if score >= 95.0 { return .thriller }
        if score >= 75.0 { return .crunchTime }
        if score >= 55.0 { return .competitive }
        return .normal
    }

    private static func badgeText(
        for game: Game,
        diff: Int,
        tier: ExcitementTier,
        leverage: LeverageMetrics,
        isCFBUpsetAlert: Bool
    ) -> String? {
        if leverage.isOvertime {
            return game.league == .mlb ? "EXTRA INNINGS" : "OT THRILLER"
        }
        if leverage.isBasesLoaded {
            return "BASES LOADED"
        }
        if isCFBUpsetAlert {
            return "UPSET ALERT"
        }
        if leverage.isRedZone {
            return "RED ZONE"
        }
        if leverage.isCrunchTime {
            return "CRUNCH TIME"
        }

        let isTightScore: Bool
        switch game.league {
        case .nba: isTightScore = diff <= 5
        case .nfl, .cfb: isTightScore = diff <= 8
        case .mlb: isTightScore = diff <= 2
        }

        if isTightScore && (tier == .competitive || tier == .crunchTime || tier == .thriller) {
            return "CLOSE GAME"
        }

        return nil
    }
}
