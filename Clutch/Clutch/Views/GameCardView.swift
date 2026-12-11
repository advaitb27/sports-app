import SwiftUI

struct GameCardView: View {
    let rankedGame: RankedGame
    let isAwayFavorite: Bool
    let isHomeFavorite: Bool
    let isFavoriteGame: Bool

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

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerRow

            VStack(spacing: 10) {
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

            situationSection

            Spacer(minLength: 0)

            if let broadcast = rankedGame.nationalBroadcast {
                watchButton(for: broadcast)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: ClutchTheme.cardCornerRadius, style: .continuous)
                .fill(ClutchTheme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: ClutchTheme.cardCornerRadius, style: .continuous)
                        .stroke(borderColor, lineWidth: ClutchTheme.hairlineWidth)
                )
        )
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack(spacing: 7) {
            // League Pill
            Text(game.league.displayName)
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(leagueAccent)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(leagueAccent.opacity(0.14))
                )
                .fixedSize(horizontal: true, vertical: false)

            // Live Status & Clock
            HStack(spacing: 4) {
                if game.isLive {
                    PulsingLiveDot(
                        color: game.state == .delayed ? ClutchTheme.redZoneAmber : ClutchTheme.liveRed,
                        size: 6
                    )
                }

                Text(statusLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(game.isLive ? ClutchTheme.primaryText : ClutchTheme.secondaryText)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if isFavoriteGame {
                Image(systemName: "star.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ClutchTheme.favoriteGold)
                    .accessibilityLabel("Favorite team playing")
            }

            if game.isLive, let badgeText = rating.badgeText, !badgeText.isEmpty {
                Text(badgeText)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(badgeForegroundColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(badgeForegroundColor.opacity(0.15))
                    )
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }

            if game.isLive {
                ExcitementMeterView(tier: rating.tier, color: badgeForegroundColor)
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
        HStack(spacing: 10) {
            TeamLogoBadge(
                url: competitor.logoURL,
                abbreviation: competitor.abbreviation,
                colorHex: competitor.colorHex,
                size: 30
            )

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    if let rank = competitor.rank, rank > 0, rank <= 25 {
                        Text("#\(rank)")
                            .font(.system(size: 11, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(ClutchTheme.tertiaryText)
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    Text(competitor.abbreviation)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(scoreEmphasisColor(isLeading: isLeading))
                        .fixedSize(horizontal: true, vertical: false)
                        .layoutPriority(1)

                    Text(competitor.shortDisplayName)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(ClutchTheme.secondaryText)
                        .lineLimit(1)
                        .truncationMode(.tail)

                    if isFavorite {
                        Circle()
                            .fill(ClutchTheme.favoriteGold)
                            .frame(width: 5, height: 5)
                            .accessibilityHidden(true)
                    }

                    if hasPossession {
                        Image(systemName: "football.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(ClutchTheme.redZoneAmber)
                            .accessibilityLabel("Possession")
                    }
                }

                if let record = competitor.record, !record.isEmpty, game.state == .pre {
                    Text(record)
                        .font(.system(size: 11, weight: .regular))
                        .monospacedDigit()
                        .foregroundStyle(ClutchTheme.tertiaryText)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if game.state == .pre {
                Text("—")
                    .font(.system(size: 20, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(ClutchTheme.tertiaryText)
                    .fixedSize(horizontal: true, vertical: false)
            } else {
                Text("\(competitor.score)")
                    .font(.system(size: 24, weight: isLeading ? .bold : .semibold))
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
                MLBDiamondView(situation: situation, inning: game.period)
            case .nfl, .cfb:
                FootballSituationView(situation: situation)
            case .nba:
                if let lastPlay = situation.lastPlayText,
                   !lastPlay.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    LastPlayStripView(text: lastPlay, accent: leagueAccent)
                }
            }
        }
    }

    // MARK: - National TV Watch Button

    private func watchButton(for broadcast: NationalBroadcast) -> some View {
        let accent = Color(hex: broadcast.accentColorHex, fallback: .white)
        return Button {
            NationalTVRouter.open(broadcast)
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "play.tv.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accent)

                Text(broadcast.buttonTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ClutchTheme.primaryText)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ClutchTheme.secondaryText)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(accent.opacity(0.14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(accent.opacity(0.36), lineWidth: ClutchTheme.hairlineWidth)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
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

    private var activeBars: Int {
        switch tier {
        case .thriller: return 4
        case .crunchTime: return 3
        case .competitive: return 2
        case .normal: return 1
        }
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(0..<4, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(index < activeBars ? color : Color.white.opacity(0.12))
                    .frame(width: 2.5, height: CGFloat(5 + index * 2))
            }
        }
        .accessibilityHidden(true)
    }
}
