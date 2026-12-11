import SwiftUI

struct DashboardView: View {
    @Environment(\.scenePhase) private var scenePhase

    let viewModel: DashboardViewModel
    let favoritesStore: FavoritesStore

    @State private var showingSettings = false
    @State private var activeSafariURL: IdentifiableURL? = nil
    @State private var showFavoriteNewsOnly = false

    private var displayedNews: [NewsArticle] {
        let base = viewModel.filteredNews
        guard showFavoriteNewsOnly, !favoritesStore.favoriteTeamIDs.isEmpty else {
            return base
        }
        return base.filter { favoritesStore.mentionsFavoriteTeam($0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            topHeaderBar

            Rectangle()
                .fill(ClutchTheme.hairline)
                .frame(height: ClutchTheme.hairlineWidth)

            GeometryReader { geometry in
                let isLandscapeSplit = geometry.size.width > geometry.size.height
                    && geometry.size.width >= 760

                if isLandscapeSplit {
                    landscapeSplitLayout(totalWidth: geometry.size.width)
                } else {
                    portraitFallbackLayout(totalWidth: geometry.size.width)
                }
            }
        }
        .background(ClutchTheme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear {
            viewModel.handleScenePhase(scenePhase)
        }
        .onChange(of: scenePhase) { _, newPhase in
            viewModel.handleScenePhase(newPhase)
        }
        .onChange(of: favoritesStore.favoriteTeamIDs) { _, newValue in
            if newValue.isEmpty {
                showFavoriteNewsOnly = false
            }
        }
        .sheet(item: $activeSafariURL) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsSheetView(
                favoritesStore: favoritesStore,
                onDemoModeChanged: {
                    viewModel.onDemoModeChanged()
                }
            )
            .presentationBackground(ClutchTheme.background)
        }
        .fullScreenCover(
            isPresented: Binding(
                get: { !favoritesStore.hasCompletedOnboarding },
                set: { isPresented in
                    if !isPresented {
                        favoritesStore.hasCompletedOnboarding = true
                    }
                }
            )
        ) {
            OnboardingView(favoritesStore: favoritesStore, isFromSettings: false)
        }
    }

    // MARK: - Top Bar

    private var topHeaderBar: some View {
        HStack(spacing: 12) {
            // Minimal Wordmark
            Text("CLUTCH")
                .font(.system(size: 16, weight: .black))
                .tracking(3.2)
                .foregroundStyle(ClutchTheme.primaryText)
                .fixedSize(horizontal: true, vertical: false)

            // Live Pulse Status
            HStack(spacing: 6) {
                if viewModel.liveGameCount > 0 {
                    PulsingLiveDot(color: ClutchTheme.liveRed, size: 6)
                }

                Text("\(viewModel.liveGameCount) LIVE")
                    .font(.system(size: 11, weight: .bold))
                    .monospacedDigit()
                    .tracking(0.6)
                    .foregroundStyle(
                        viewModel.liveGameCount > 0
                            ? ClutchTheme.primaryText
                            : ClutchTheme.tertiaryText
                    )

                if let updated = viewModel.lastScoresUpdated {
                    Text("· \(ClutchFormatters.updatedClockString(from: updated))")
                        .font(.system(size: 11, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(ClutchTheme.tertiaryText)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(ClutchTheme.pillSurface)
                    .overlay(
                        Capsule()
                            .stroke(ClutchTheme.subtleHairline, lineWidth: ClutchTheme.hairlineWidth)
                    )
            )
            .fixedSize(horizontal: true, vertical: false)

            // Subtle League Filter Pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    leagueFilterPill(title: "All", league: nil)
                    ForEach(League.allCases) { league in
                        leagueFilterPill(title: league.displayName, league: league)
                    }
                }
                .padding(.vertical, 1)
            }

            // Demo Mode Indicator Pill
            if favoritesStore.isDemoMode {
                Button {
                    showingSettings = true
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(ClutchTheme.demoPurple)
                            .frame(width: 6, height: 6)
                        Text("DEMO")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.7)
                            .foregroundStyle(ClutchTheme.demoPurple)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(ClutchTheme.demoPurple.opacity(0.14))
                            .overlay(
                                Capsule()
                                    .stroke(ClutchTheme.demoPurple.opacity(0.35), lineWidth: ClutchTheme.hairlineWidth)
                            )
                    )
                }
                .buttonStyle(ClutchPressButtonStyle())
                .fixedSize(horizontal: true, vertical: false)
            }

            // Refresh Button
            Button {
                Task {
                    await viewModel.refreshAll()
                }
            } label: {
                Group {
                    if viewModel.isLoadingScores {
                        ProgressView()
                            .controlSize(.small)
                            .tint(ClutchTheme.secondaryText)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(ClutchTheme.secondaryText)
                    }
                }
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(ClutchTheme.pillSurface)
                        .overlay(
                            Circle()
                                .stroke(ClutchTheme.subtleHairline, lineWidth: ClutchTheme.hairlineWidth)
                        )
                )
            }
            .buttonStyle(ClutchPressButtonStyle())
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityLabel("Refresh scores and news")

            // Discreet Settings Gear
            Button {
                showingSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(ClutchTheme.secondaryText)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(ClutchTheme.pillSurface)
                            .overlay(
                                Circle()
                                    .stroke(ClutchTheme.subtleHairline, lineWidth: ClutchTheme.hairlineWidth)
                            )
                    )
            }
            .buttonStyle(ClutchPressButtonStyle())
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityLabel("Open settings")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(ClutchTheme.background)
    }

    private func hasLiveGames(in league: League) -> Bool {
        viewModel.allGames.contains { $0.league == league && $0.isLive }
    }

    private func leagueFilterPill(title: String, league: League?) -> some View {
        let isSelected = viewModel.selectedLeague == league
        let accent: Color = {
            if let league {
                return Color(hex: league.accentColorHex, fallback: .white)
            }
            return .white
        }()
        let showLiveIndicator = league.map { hasLiveGames(in: $0) } ?? false

        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                viewModel.selectedLeague = league
            }
        } label: {
            HStack(spacing: 5) {
                if showLiveIndicator {
                    Circle()
                        .fill(ClutchTheme.liveRed)
                        .frame(width: 5, height: 5)
                }

                Text(title)
                    .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                    .tracking(0.4)
                    .foregroundStyle(isSelected ? ClutchTheme.primaryText : ClutchTheme.tertiaryText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(isSelected ? accent.opacity(0.18) : Color.clear)
                    .overlay(
                        Capsule()
                            .stroke(
                                isSelected ? accent.opacity(0.45) : ClutchTheme.subtleHairline,
                                lineWidth: ClutchTheme.hairlineWidth
                            )
                    )
            )
        }
        .buttonStyle(ClutchPressButtonStyle())
    }

    // MARK: - Landscape Split (~67% Scores / ~33% News)

    private func landscapeSplitLayout(totalWidth: CGFloat) -> some View {
        let newsWidth = min(max(totalWidth * 0.33, 320), 440)
        let scoresWidth = max(totalWidth - newsWidth - ClutchTheme.hairlineWidth, 420)

        return HStack(spacing: 0) {
            ScrollView {
                scoresContent(paneWidth: scoresWidth)
                    .padding(18)
            }
            .refreshable {
                await viewModel.refreshAll()
            }
            .frame(width: scoresWidth)

            Rectangle()
                .fill(ClutchTheme.hairline)
                .frame(width: ClutchTheme.hairlineWidth)

            newsRailPane
                .frame(width: newsWidth)
        }
    }

    // MARK: - Portrait / Narrow Split Fallback

    private func portraitFallbackLayout(totalWidth: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                scoresContent(paneWidth: totalWidth)
                    .padding(.horizontal, 16)
                    .padding(.top, 16)

                Rectangle()
                    .fill(ClutchTheme.hairline)
                    .frame(height: ClutchTheme.hairlineWidth)

                VStack(alignment: .leading, spacing: 0) {
                    newsRailHeader
                    newsListStack
                }
                .padding(.bottom, 24)
            }
        }
        .refreshable {
            await viewModel.refreshAll()
        }
    }

    // MARK: - Live Scores Canvas

    private func scoresContent(paneWidth: CGFloat) -> some View {
        let columnCount = paneWidth >= 600 ? 2 : 1
        let columns = Array(
            repeating: GridItem(.flexible(minimum: 260), spacing: 14, alignment: .top),
            count: columnCount
        )

        return VStack(alignment: .leading, spacing: 16) {
            if let errorMessage = viewModel.scoresErrorMessage {
                inlineErrorBanner(message: errorMessage) {
                    Task { await viewModel.refreshScores() }
                }
            }

            if viewModel.isLoadingScores && viewModel.lastScoresUpdated == nil && viewModel.allGames.isEmpty {
                sectionHeader(
                    title: "LOADING LIVE SCORES",
                    subtitle: "Fetching NBA, CFB, NFL & MLB"
                )

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(0..<4, id: \.self) { _ in
                        skeletonGameCard
                    }
                }
            } else if !viewModel.rankedLiveGames.isEmpty {
                sectionHeader(
                    title: "LIVE NOW",
                    subtitle: "Ranked most to least exciting"
                )

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(viewModel.rankedLiveGames) { rankedGame in
                        gameCard(for: rankedGame)
                    }
                }

                if !viewModel.upcomingGames.isEmpty {
                    sectionHeader(
                        title: "UPCOMING TODAY",
                        subtitle: "Sorted by your teams & start time"
                    )
                    .padding(.top, 8)

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(viewModel.upcomingGames) { rankedGame in
                            gameCard(for: rankedGame)
                        }
                    }
                }

                if !viewModel.recentFinalGames.isEmpty {
                    sectionHeader(
                        title: "RECENT FINALS",
                        subtitle: nil
                    )
                    .padding(.top, 8)

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(viewModel.recentFinalGames) { rankedGame in
                            gameCard(for: rankedGame)
                        }
                    }
                }
            } else {
                emptyLiveBanner

                if !viewModel.upcomingGames.isEmpty {
                    sectionHeader(
                        title: "UPCOMING TODAY",
                        subtitle: "Sorted by your teams & start time"
                    )

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(viewModel.upcomingGames) { rankedGame in
                            gameCard(for: rankedGame)
                        }
                    }
                }

                if !viewModel.recentFinalGames.isEmpty {
                    sectionHeader(
                        title: "RECENT FINALS",
                        subtitle: nil
                    )
                    .padding(.top, viewModel.upcomingGames.isEmpty ? 0 : 8)

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(viewModel.recentFinalGames) { rankedGame in
                            gameCard(for: rankedGame)
                        }
                    }
                }
            }
        }
    }

    private func gameCard(for rankedGame: RankedGame) -> some View {
        let game = rankedGame.game
        return GameCardView(
            rankedGame: rankedGame,
            isAwayFavorite: favoritesStore.isFavoriteCompetitor(game.awayTeam, league: game.league),
            isHomeFavorite: favoritesStore.isFavoriteCompetitor(game.homeTeam, league: game.league),
            isFavoriteGame: favoritesStore.isFavoriteGame(game)
        )
    }

    private var skeletonGameCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 40, height: 16)
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 68, height: 14)
                Spacer()
            }

            ForEach(0..<2, id: \.self) { _ in
                HStack(spacing: 10) {
                    Circle()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 30, height: 30)
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 110, height: 14)
                    Spacer()
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                        .frame(width: 32, height: 22)
                }
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: ClutchTheme.cardCornerRadius, style: .continuous)
                .fill(ClutchTheme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: ClutchTheme.cardCornerRadius, style: .continuous)
                        .stroke(ClutchTheme.subtleHairline, lineWidth: ClutchTheme.hairlineWidth)
                )
        )
        .redacted(reason: .placeholder)
    }

    private var emptyLiveBanner: some View {
        HStack(spacing: 14) {
            Image(systemName: "sportscourt")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(ClutchTheme.tertiaryText)

            VStack(alignment: .leading, spacing: 3) {
                Text(
                    viewModel.selectedLeague.map { "No Live \($0.displayName) Games Right Now" }
                        ?? "No Live Games Right Now"
                )
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(ClutchTheme.primaryText)

                Text(
                    viewModel.upcomingGames.isEmpty
                        ? "Live matchups across NBA, CFB, NFL, and MLB will appear here automatically."
                        : "Showing today's upcoming slate below. Live games take priority as soon as they tip off."
                )
                .font(.system(size: 13))
                .foregroundStyle(ClutchTheme.secondaryText)
            }

            Spacer(minLength: 8)

            if !favoritesStore.isDemoMode {
                Button {
                    favoritesStore.isDemoMode = true
                    viewModel.onDemoModeChanged()
                } label: {
                    Text("Try Demo Mode")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ClutchTheme.primaryText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(ClutchTheme.demoPurple.opacity(0.20))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(ClutchTheme.demoPurple.opacity(0.45), lineWidth: ClutchTheme.hairlineWidth)
                                )
                        )
                }
                .buttonStyle(ClutchPressButtonStyle())
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: ClutchTheme.cardCornerRadius, style: .continuous)
                .fill(ClutchTheme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: ClutchTheme.cardCornerRadius, style: .continuous)
                        .stroke(ClutchTheme.hairline, lineWidth: ClutchTheme.hairlineWidth)
                )
        )
    }

    private func inlineErrorBanner(message: String, onRetry: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ClutchTheme.redZoneAmber)

            Text(message)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(ClutchTheme.secondaryText)
                .lineLimit(2)

            Spacer(minLength: 6)

            Button("Retry", action: onRetry)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(ClutchTheme.primaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(ClutchTheme.pillSurface)
                        .overlay(
                            Capsule()
                                .stroke(ClutchTheme.hairline, lineWidth: ClutchTheme.hairlineWidth)
                        )
                )
                .buttonStyle(ClutchPressButtonStyle())
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(ClutchTheme.redZoneAmber.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(ClutchTheme.redZoneAmber.opacity(0.28), lineWidth: ClutchTheme.hairlineWidth)
                )
        )
    }

    private func sectionHeader(title: String, subtitle: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(ClutchTheme.tertiaryText)

            if let subtitle {
                Text("· \(subtitle)")
                    .font(.system(size: 11, weight: .regular))
                    .foregroundStyle(ClutchTheme.tertiaryText.opacity(0.75))
            }

            Spacer()
        }
    }

    // MARK: - Breaking News Rail

    private var newsRailPane: some View {
        VStack(spacing: 0) {
            newsRailHeader

            Rectangle()
                .fill(ClutchTheme.subtleHairline)
                .frame(height: ClutchTheme.hairlineWidth)

            ScrollView {
                newsListStack
                    .padding(.bottom, 20)
            }
            .refreshable {
                await viewModel.refreshNews()
            }
        }
        .background(ClutchTheme.background)
    }

    private var newsRailHeader: some View {
        HStack(spacing: 8) {
            Text("BREAKING NEWS")
                .font(.system(size: 11, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(ClutchTheme.tertiaryText)

            if !favoritesStore.favoriteTeamIDs.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        showFavoriteNewsOnly.toggle()
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: showFavoriteNewsOnly ? "star.fill" : "star")
                            .font(.system(size: 8, weight: .bold))
                        Text("MY TEAMS")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(0.5)
                    }
                    .foregroundStyle(showFavoriteNewsOnly ? ClutchTheme.favoriteGold : ClutchTheme.tertiaryText)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill(showFavoriteNewsOnly ? ClutchTheme.favoriteGold.opacity(0.15) : ClutchTheme.pillSurface)
                            .overlay(
                                Capsule()
                                    .stroke(
                                        showFavoriteNewsOnly ? ClutchTheme.favoriteHairline : ClutchTheme.subtleHairline,
                                        lineWidth: ClutchTheme.hairlineWidth
                                    )
                            )
                    )
                }
                .buttonStyle(ClutchPressButtonStyle())
            }

            Spacer()

            if viewModel.isLoadingNews {
                ProgressView()
                    .controlSize(.mini)
                    .tint(ClutchTheme.tertiaryText)
            } else if let updated = viewModel.lastNewsUpdated {
                Text(ClutchFormatters.updatedClockString(from: updated))
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(ClutchTheme.tertiaryText)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private var newsListStack: some View {
        LazyVStack(spacing: 0) {
            if let errorMessage = viewModel.newsErrorMessage {
                inlineErrorBanner(message: errorMessage) {
                    Task { await viewModel.refreshNews() }
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 4)
            }

            if displayedNews.isEmpty {
                VStack(spacing: 6) {
                    Text(showFavoriteNewsOnly ? "No News for Your Teams Yet" : "No Breaking News Yet")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ClutchTheme.secondaryText)
                    Text(
                        showFavoriteNewsOnly
                            ? "Switch off My Teams or pull to refresh."
                            : "Pull to refresh or switch leagues."
                    )
                    .font(.system(size: 12))
                    .foregroundStyle(ClutchTheme.tertiaryText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 48)
                .padding(.horizontal, 16)
            } else {
                ForEach(Array(displayedNews.enumerated()), id: \.element.id) { index, article in
                    NewsRowView(
                        article: article,
                        isFavoriteRelated: favoritesStore.mentionsFavoriteTeam(article),
                        onTap: {
                            if let url = article.articleURL {
                                activeSafariURL = IdentifiableURL(url: url)
                            }
                        }
                    )

                    if index < displayedNews.count - 1 {
                        Rectangle()
                            .fill(ClutchTheme.subtleHairline)
                            .frame(height: ClutchTheme.hairlineWidth)
                            .padding(.horizontal, 14)
                    }
                }
            }
        }
    }
}
