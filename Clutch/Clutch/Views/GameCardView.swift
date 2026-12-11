import SwiftUI

enum CardDensity: Equatable, Sendable {
    case spacious     // 1–4 games
    case standard     // 5–6 games
    case compact      // 7–12 games
    case ultraCompact // 13+ games

    static func resolve(gameCount: Int, cellHeight: CGFloat, cellWidth: CGFloat) -> CardDensity {
        if gameCount >= 13 || cellHeight < 128 || cellWidth < 215 {
            return .ultraCompact
        }
        if gameCount >= 7 || cellHeight < 170 || cellWidth < 275 {
            return .compact
        }
        if gameCount >= 5 || cellHeight < 215 {
            return .standard
        }
        return .spacious
    }
}

struct GameCardView: View {
    let rankedGame: RankedGame
    let isAwayFavorite: Bool
    let isHomeFavorite: Bool
    let isFavoriteGame: Bool
    var density: CardDensity = .standard

    private var game: Game { rankedGame.game }
    private var rating: ExcitementRating { rankedGame.rating }

    private var leagueAccent: Color {
        Color(hex: game.league.accentColorHex, fallback: .white)
    }

    private var borderColor: Color {
        if isFavoriteGame {
            return ClutchTheme.favoriteHairline
        }
        if game.isLive && rating.tier == .thriller {
            return ClutchTheme.thrillerAccent.opacity(0.38)
        }
        if game.isLive && rating.tier == .crunchTime {
            return ClutchTheme.crunchAccent.opacity(0.26)
        }
        return ClutchTheme.hairline
    }

    // MARK: - Density-Adaptive Metrics

    private var cardPadding: CGFloat {
        switch density {
        case .spacious: return 15
        case .standard: return 13
        case .compact: return 10
        case .ultraCompact: return 8
        }
    }

    private var sectionSpacing: CGFloat {
        switch density {
        case .spacious: return 12
        case .standard: return 10
        case .compact: return 7
        case .ultraCompact: return 5
        }
    }

    private var teamRowSpacing: CGFloat {
        switch density {
        case .spacious: return 10
        case .standard: return 8
        case .compact: return 6
        case .ultraCompact: return 4
        }
    }

    private var logoSize: CGFloat {
        switch density {
        case .spacious: return 32
        case .standard: return 28
        case .compact: return 23
        case .ultraCompact: return 19
        }
    }

    private var abbrFontSize: CGFloat {
        switch density {
        case .spacious: return 16
        case .standard: return 15
        case .compact: return 13
        case .ultraCompact: return 12
        }
    }

    private var scoreFontSize: CGFloat {
        switch density {
        case .spacious: return 25
        case .standard: return 23
        case .compact: return 19
        case .ultraCompact: return 16
        }
    }

    private var cornerRadius: CGFloat {
        density == .ultraCompact ? 10 : ClutchTheme.cardCornerRadius
    }

    var body: some View {
        VStack(alignment: .leading, spacing: sectionSpacing) {
            headerRow

            VStack(spacing: teamRowSpacing) {
                teamRow(
                    competitor: game.awayTeam,
                    isFavorite: isAwayFavorite,
                    hasPossession: hasPossession(for: game.awayTeam),
                    isLeading: isLeading(game.awayTeam, opponent: game.homeTeam)
                )

                teamRow(
                    competitor: game.homeTeam,
                    isFavorite: isHomeFavorite,
                    hasPossession: hasPossession(for: game.homeTeam),
                    isLeading: isLeading(game.homeTeam, opponent: game.awayTeam)
                )
            }

            if density != .ultraCompact {
                situationSection
            }

            Spacer(minLength: 0)

            if let broadcast = rankedGame.nationalBroadcast {
                watchButton(for: broadcast)
            }
        }
        .padding(cardPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(ClutchTheme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(borderColor, lineWidth: ClutchTheme.hairlineWidth)
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack(spacing: density == .ultraCompact ? 4 : 6) {
            // League Pill
            Text(game.league.displayName)
                .font(.system(size: density == .ultraCompact ? 8.5 : 10, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(leagueAccent)
                .padding(.horizontal, density == .ultraCompact ? 5 : 7)
                .padding(.vertical, density == .ultraCompact ? 2 : 3)
                .background(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(leagueAccent.opacity(0.14))
                )
                .fixedSize(horizontal: true, vertical: false)

            // Live Status & Clock
            HStack(spacing: 3) {
                if game.isLive {
                    PulsingLiveDot(
                        color: game.state == .delayed ? ClutchTheme.redZoneAmber : ClutchTheme.liveRed,
                        size: density == .ultraCompact ? 4.5 : 5.5
                    )
                }

                Text(statusLabel)
                    .font(.system(size: density == .ultraCompact ? 10 : (density == .compact ? 11 : 12), weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(game.isLive ? ClutchTheme.primaryText : ClutchTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            Spacer(minLength: 2)

            if isFavoriteGame {
                Image(systemName: "star.fill")
                    .font(.system(size: density == .ultraCompact ? 8.5 : 10, weight: .semibold))
                    .foregroundStyle(ClutchTheme.favoriteGold)
                    .accessibilityLabel("Favorite team playing")
            }

            if game.isLive,
               density != .ultraCompact,
               let badgeText = rating.badgeText,
               !badgeText.isEmpty {
                Text(badgeText)
                    .font(.system(size: density == .compact ? 8.5 : 10, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(badgeForegroundColor)
                    .padding(.horizontal, density == .compact ? 5 : 7)
                    .padding(.vertical, density == .compact ? 2 : 3)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(badgeForegroundColor.opacity(0.15))
                    )
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }

            if game.isLive {
                ExcitementMeterView(
                    tier: rating.tier,
                    color: badgeForegroundColor,
                    compact: density == .ultraCompact
                )
            }
        }
    }

    private var statusLabel: String {
        switch game.state {
        case .pre:
            if !game.shortStatusDetail.isEmpty {
                return game.shortStatusDetail
            }
            return ClutchFormatters.upcomingStartString(from: game.startDate)
        case .live, .delayed:
            if !game.shortStatusDetail.isEmpty {
                return game.shortStatusDetail
            }
            if !game.statusDetail.isEmpty {
                return game.statusDetail
            }
            return game.displayClock.isEmpty ? "LIVE" : game.displayClock
        case .final:
            return game.shortStatusDetail.isEmpty ? "FINAL" : game.shortStatusDetail
        case .postponed:
            return "PPD"
        }
    }

    private var badgeForegroundColor: Color {
        switch rating.tier {
        case .thriller:
            return ClutchTheme.thrillerAccent
        case .crunchTime:
            return ClutchTheme.crunchAccent
        case .competitive:
            return ClutchTheme.competitiveAccent
        case .normal:
            return ClutchTheme.tertiaryText
        }
    }

    // MARK: - Team Row

    private func teamRow(
        competitor: GameCompetitor,
        isFavorite: Bool,
        hasPossession: Bool,
        isLeading: Bool
    ) -> some View {
        HStack(spacing: density == .ultraCompact ? 6 : 9) {
            TeamLogoBadge(
                url: competitor.logoURL,
                abbreviation: competitor.abbreviation,
                colorHex: competitor.colorHex,
                size: logoSize
            )

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    if let rank = competitor.rank, rank > 0, rank <= 25 {
                        Text("#\(rank)")
                            .font(.system(size: density == .ultraCompact ? 9 : 11, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(ClutchTheme.tertiaryText)
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    Text(competitor.abbreviation)
                        .font(.system(size: abbrFontSize, weight: .bold))
                        .foregroundStyle(scoreEmphasisColor(isLeading: isLeading))
                        .fixedSize(horizontal: true, vertical: false)
                        .layoutPriority(1)

                    if density == .spacious || density == .standard {
                        Text(competitor.shortDisplayName)
                            .font(.system(size: density == .spacious ? 14 : 13, weight: .medium))
                            .foregroundStyle(ClutchTheme.secondaryText)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    } else if density == .compact {
                        Text(competitor.shortDisplayName)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(ClutchTheme.secondaryText)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }

                    if isFavorite {
                        Circle()
                            .fill(ClutchTheme.favoriteGold)
                            .frame(width: 4.5, height: 4.5)
                            .accessibilityHidden(true)
                    }

                    if hasPossession {
                        Image(systemName: "football.fill")
                            .font(.system(size: density == .ultraCompact ? 7.5 : 9))
                            .foregroundStyle(ClutchTheme.redZoneAmber)
                            .accessibilityLabel("Possession")
                    }
                }

                if let record = competitor.record,
                   !record.isEmpty,
                   game.state == .pre,
                   density != .ultraCompact {
                    Text(record)
                        .font(.system(size: 11, weight: .regular))
                        .monospacedDigit()
                        .foregroundStyle(ClutchTheme.tertiaryText)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            if game.state == .pre {
                Text("—")
                    .font(.system(size: scoreFontSize - 3, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(ClutchTheme.tertiaryText)
                    .fixedSize(horizontal: true, vertical: false)
            } else {
                Text("\(competitor.score)")
                    .font(.system(size: scoreFontSize, weight: isLeading ? .bold : .semibold))
                    .monospacedDigit()
                    .foregroundStyle(scoreEmphasisColor(isLeading: isLeading))
                    .fixedSize(horizontal: true, vertical: false)
                    .layoutPriority(2)
                    .contentTransition(.numericText())
            }
        }
    }

    private func hasPossession(for competitor: GameCompetitor) -> Bool {
        guard game.isLive,
              game.league == .nfl || game.league == .cfb,
              let possessionId = game.situation?.possessionTeamId,
              !possessionId.isEmpty else {
            return false
        }
        return possessionId.caseInsensitiveCompare(competitor.id) == .orderedSame
            || possessionId.caseInsensitiveCompare(competitor.abbreviation) == .orderedSame
    }

    private func isLeading(_ team: GameCompetitor, opponent: GameCompetitor) -> Bool {
        if game.state == .pre { return true }
        if team.score == opponent.score { return true }
        return team.score > opponent.score
    }

    private func scoreEmphasisColor(isLeading: Bool) -> Color {
        if game.state == .pre { return ClutchTheme.primaryText }
        return isLeading ? ClutchTheme.primaryText : ClutchTheme.secondaryText
    }

    // MARK: - Sport Situation

    @ViewBuilder
    private var situationSection: some View {
        if game.isLive, let situation = game.situation {
            switch game.league {
            case .mlb:
                MLBDiamondView(
                    situation: situation,
                    inning: game.period,
                    compact: density == .compact
                )
            case .nfl, .cfb:
                FootballSituationView(
                    situation: situation,
                    compact: density == .compact
                )
            case .nba:
                if density == .spacious || density == .standard,
                   let lastPlay = situation.lastPlayText,
                   !lastPlay.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    LastPlayStripView(text: lastPlay, accent: leagueAccent)
                }
            }
        }
    }

    // MARK: - National TV Watch Button

    private func watchButton(for broadcast: NationalBroadcast) -> some View {
        let accent = Color(hex: broadcast.accentColorHex, fallback: .white)
        let isDense = density == .compact || density == .ultraCompact
        let labelText = density == .ultraCompact ? broadcast.displayName : broadcast.buttonTitle

        return Button {
            NationalTVRouter.open(broadcast)
        } label: {
            HStack(spacing: isDense ? 5 : 7) {
                Image(systemName: "play.tv.fill")
                    .font(.system(size: density == .ultraCompact ? 9 : 11, weight: .semibold))
                    .foregroundStyle(accent)

                Text(labelText)
                    .font(.system(size: density == .ultraCompact ? 10 : (density == .compact ? 11 : 12), weight: .semibold))
                    .foregroundStyle(ClutchTheme.primaryText)
                    .lineLimit(1)

                Spacer(minLength: 2)

                Image(systemName: "arrow.up.right")
                    .font(.system(size: density == .ultraCompact ? 8.5 : 10, weight: .semibold))
                    .foregroundStyle(ClutchTheme.secondaryText)
            }
            .padding(.horizontal, isDense ? 8 : 11)
            .padding(.vertical, density == .ultraCompact ? 4.5 : (density == .compact ? 6 : 8))
            .background(
                RoundedRectangle(cornerRadius: isDense ? 7 : 9, style: .continuous)
                    .fill(accent.opacity(0.14))
                    .overlay(
                        RoundedRectangle(cornerRadius: isDense ? 7 : 9, style: .continuous)
                            .stroke(accent.opacity(0.36), lineWidth: ClutchTheme.hairlineWidth)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: isDense ? 7 : 9, style: .continuous))
        }
        .buttonStyle(ClutchPressButtonStyle())
        .accessibilityLabel(broadcast.buttonTitle)
        .accessibilityHint("Opens the \(broadcast.displayName) app")
    }
}

// MARK: - Subtle Excitement Meter

private struct ExcitementMeterView: View {
    let tier: ExcitementTier
    let color: Color
    var compact: Bool = false

    private var activeBars: Int {
        switch tier {
        case .thriller: return 4
        case .crunchTime: return 3
        case .competitive: return 2
        case .normal: return 1
        }
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: compact ? 1.5 : 2) {
            ForEach(0..<4, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(index < activeBars ? color : Color.white.opacity(0.12))
                    .frame(
                        width: compact ? 2 : 2.5,
                        height: CGFloat((compact ? 3.5 : 5) + Double(index) * (compact ? 1.5 : 2))
                    )
            }
        }
        .accessibilityHidden(true)
    }
}
