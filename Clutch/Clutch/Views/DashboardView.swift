import SwiftUI

struct DashboardView: View {
    @Environment(\.scenePhase) private var scenePhase

    let viewModel: DashboardViewModel
    let favoritesStore: FavoritesStore

    private enum ScoresMode: Hashable {
        case live
        case schedule
    }

    private enum RailMode: Hashable {
        case news
        case highlights
    }

    @State private var scoresMode: ScoresMode = .live
    @State private var railMode: RailMode = .news
    @State private var showingSettings = false
    @State private var activeSafariURL: IdentifiableURL? = nil
    @State private var showFavoriteNewsOnly = false
    @State private var highlightPlayer = HighlightPlayerController()
    @State private var isTheaterExpanded = false

    private var displayedNews: [NewsArticle] {
        let base = viewModel.filteredNews
        guard showFavoriteNewsOnly, !favoritesStore.favoriteTeamIDs.isEmpty else {
            return base
        }
        return base.filter { favoritesStore.mentionsFavoriteTeam($0) }
    }

    private var displayedHighlights: [HighlightClip] {
        let base = viewModel.filteredHighlights
        guard showFavoriteNewsOnly, !favoritesStore.favoriteTeamIDs.isEmpty else {
            return base
        }
        return base.filter { favoritesStore.mentionsFavoriteTeam($0) }
    }

    private var scheduleCount: Int {
        viewModel.upcomingGames.count + viewModel.recentFinalGames.count
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                topHeaderBar

                Rectangle()
                    .fill(ClutchTheme.hairline)
                    .frame(height: ClutchTheme.hairlineWidth)

                GeometryReader { geometry in
                    let isLandscapeSplit = geometry.size.width > geometry.size.height
                        && geometry.size.width >= 760

                    if isLandscapeSplit {
                        landscapeSplitLayout(totalWidth: geometry.size.width, totalHeight: geometry.size.height)
                    } else {
                        portraitFallbackLayout(totalWidth: geometry.size.width)
                    }
                }
            }
            .background(ClutchTheme.background.ignoresSafeArea())

            if isTheaterExpanded, let clip = activeTheaterClip {
                theaterModeOverlay(for: clip)
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            viewModel.handleScenePhase(scenePhase)
        }
        .onDisappear {
            highlightPlayer.stopAndCleanup()
        }
        .onChange(of: scenePhase) { _, newPhase in
            viewModel.handleScenePhase(newPhase)
            if newPhase != .active {
                highlightPlayer.pause()
            }
        }
        .onChange(of: railMode) { _, newMode in
            if newMode != .highlights {
                isTheaterExpanded = false
                highlightPlayer.stopAndCleanup()
            }
        }
        .onChange(of: favoritesStore.favoriteTeamIDs) { _, newValue in
            if newValue.isEmpty {
                showFavoriteNewsOnly = false
            }
        }
        .onChange(of: viewModel.rankedLiveGames.isEmpty) { _, isEmpty in
            if isEmpty && scoresMode == .schedule {
                scoresMode = .live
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
            .accessibilityLabel("Refresh scores, news, and highlights")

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

    // MARK: - Landscape Split (~67% Scores / ~33% News & Highlights)

    private func landscapeSplitLayout(totalWidth: CGFloat, totalHeight: CGFloat) -> some View {
        let newsWidth = min(max(totalWidth * 0.33, 320), 440)
        let scoresWidth = max(totalWidth - newsWidth - ClutchTheme.hairlineWidth, 420)

        return HStack(spacing: 0) {
            landscapeScoresPane(paneWidth: scoresWidth, paneHeight: totalHeight)
                .frame(width: scoresWidth, height: totalHeight)

            Rectangle()
                .fill(ClutchTheme.hairline)
                .frame(width: ClutchTheme.hairlineWidth)

            rightRailPane
                .frame(width: newsWidth, height: totalHeight)
        }
    }

    // MARK: - Zero-Scroll Adaptive Live Scores Pane (Landscape)

    private func landscapeScoresPane(paneWidth: CGFloat, paneHeight: CGFloat) -> some View {
        let liveGames = viewModel.rankedLiveGames

        return VStack(spacing: 0) {
            if let errorMessage = viewModel.scoresErrorMessage {
                inlineErrorBanner(message: errorMessage) {
                    Task { await viewModel.refreshScores() }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }

            if viewModel.isLoadingScores && viewModel.lastScoresUpdated == nil && viewModel.allGames.isEmpty {
                ScrollView {
                    loadingSkeletonContent(paneWidth: paneWidth)
                        .padding(16)
                }
            } else if !liveGames.isEmpty {
                liveBoardHeaderBar(liveCount: liveGames.count)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 10)

                if scoresMode == .live || scheduleCount == 0 {
                    GeometryReader { gridGeo in
                        adaptiveZeroScrollLiveGrid(
                            games: liveGames,
                            availableWidth: gridGeo.size.width,
                            availableHeight: gridGeo.size.height
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
                } else {
                    ScrollView {
                        scheduleOnlyContent(paneWidth: paneWidth)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 18)
                    }
                    .refreshable {
                        await viewModel.refreshAll()
                    }
                }
            } else {
                ScrollView {
                    emptyLiveAndScheduleContent(paneWidth: paneWidth)
                        .padding(16)
                }
                .refreshable {
                    await viewModel.refreshAll()
                }
            }
        }
        .background(ClutchTheme.background)
    }

    private func liveBoardHeaderBar(liveCount: Int) -> some View {
        HStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(scoresMode == .live || scheduleCount == 0 ? "LIVE NOW" : "TODAY'S SCHEDULE")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(ClutchTheme.tertiaryText)

                Text(
                    scoresMode == .live || scheduleCount == 0
                        ? "· Ranked most to least exciting"
                        : "· Upcoming & recent finals"
                )
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(ClutchTheme.tertiaryText.opacity(0.75))
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            if scheduleCount > 0 {
                HStack(spacing: 3) {
                    scoresModeButton(title: "Live (\(liveCount))", mode: .live)
                    scoresModeButton(title: "Schedule (\(scheduleCount))", mode: .schedule)
                }
                .padding(3)
                .background(
                    Capsule()
                        .fill(ClutchTheme.pillSurface)
                        .overlay(
                            Capsule()
                                .stroke(ClutchTheme.subtleHairline, lineWidth: ClutchTheme.hairlineWidth)
                        )
                )
                .fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private func scoresModeButton(title: String, mode: ScoresMode) -> some View {
        let isSelected = scoresMode == mode
        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                scoresMode = mode
            }
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                .monospacedDigit()
                .foregroundStyle(isSelected ? ClutchTheme.primaryText : ClutchTheme.tertiaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.white.opacity(0.14) : Color.clear)
                )
        }
        .buttonStyle(ClutchPressButtonStyle())
    }

    private struct LiveGridMetrics {
        let columns: Int
        let rows: Int
        let spacing: CGFloat
        let cellWidth: CGFloat
        let cellHeight: CGFloat
        let density: CardDensity
        let needsVerticalScrollFallback: Bool
    }

    private func computeLiveGridMetrics(
        count: Int,
        availableWidth: CGFloat,
        availableHeight: CGFloat
    ) -> LiveGridMetrics {
        let safeCount = max(count, 1)
        let safeW = max(availableWidth, 260)
        let safeH = max(availableHeight, 200)
        let spacing: CGFloat = safeCount >= 13 ? 8 : (safeCount >= 7 ? 10 : 14)

        let maxCols = min(safeCount, max(2, Int(safeW / 172)))
        let minCols = safeCount == 1 ? 1 : 2

        var bestCols = minCols
        var bestRows = Int(ceil(Double(safeCount) / Double(minCols)))
        var bestScore: CGFloat = -1
        var bestCellW: CGFloat = safeW
        var bestCellH: CGFloat = safeH

        for cols in minCols...max(minCols, maxCols) {
            let rows = Int(ceil(Double(safeCount) / Double(cols)))
            let cellW = (safeW - CGFloat(cols - 1) * spacing) / CGFloat(cols)
            let cellH = (safeH - CGFloat(rows - 1) * spacing) / CGFloat(rows)

            // Target readable card aspect ratio (~1.75:1 width:height)
            let effectiveScale = min(cellW / 1.75, cellH)
            let emptySlots = CGFloat(cols * rows - safeCount)
            let wastePenalty = emptySlots * 3.0
            let minWidthPenalty: CGFloat = cellW < 175 ? 40 : 0
            let score = effectiveScale - wastePenalty - minWidthPenalty

            if score > bestScore {
                bestScore = score
                bestCols = cols
                bestRows = rows
                bestCellW = cellW
                bestCellH = cellH
            }
        }

        let needsScrollFallback = bestCellH < 92
        let clampedCellH: CGFloat
        if needsScrollFallback {
            clampedCellH = 104
        } else if safeCount <= 2 {
            clampedCellH = min(bestCellH, 260)
        } else if safeCount <= 4 {
            clampedCellH = min(bestCellH, 290)
        } else {
            clampedCellH = bestCellH
        }

        let density = CardDensity.resolve(
            gameCount: safeCount,
            cellHeight: clampedCellH,
            cellWidth: bestCellW
        )

        return LiveGridMetrics(
            columns: bestCols,
            rows: bestRows,
            spacing: spacing,
            cellWidth: max(bestCellW, 140),
            cellHeight: clampedCellH,
            density: density,
            needsVerticalScrollFallback: needsScrollFallback
        )
    }

    @ViewBuilder
    private func adaptiveZeroScrollLiveGrid(
        games: [RankedGame],
        availableWidth: CGFloat,
        availableHeight: CGFloat
    ) -> some View {
        let metrics = computeLiveGridMetrics(
            count: games.count,
            availableWidth: availableWidth,
            availableHeight: availableHeight
        )

        let gridContent = VStack(alignment: .leading, spacing: metrics.spacing) {
            ForEach(0..<metrics.rows, id: \.self) { row in
                HStack(spacing: metrics.spacing) {
                    ForEach(0..<metrics.columns, id: \.self) { col in
                        let index = row * metrics.columns + col
                        if index < games.count {
                            gameCard(for: games[index], density: metrics.density)
                                .frame(width: metrics.cellWidth, height: metrics.cellHeight)
                        } else {
                            Color.clear
                                .frame(width: metrics.cellWidth, height: metrics.cellHeight)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

        if metrics.needsVerticalScrollFallback {
            ScrollView {
                gridContent
            }
        } else {
            gridContent
        }
    }

    // MARK: - Portrait / Narrow Split Fallback

    private func portraitFallbackLayout(totalWidth: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                portraitScoresContent(paneWidth: totalWidth)
                    .padding(.horizontal, 16)
                    .padding(.top, 16)

                Rectangle()
                    .fill(ClutchTheme.hairline)
                    .frame(height: ClutchTheme.hairlineWidth)

                VStack(alignment: .leading, spacing: 0) {
                    rightRailHeader
                    if railMode == .news {
                        newsListStack
                    } else {
                        highlightsFeedView
                            .frame(minHeight: 460)
                    }
                }
                .padding(.bottom, 24)
            }
        }
        .refreshable {
            await viewModel.refreshAll()
        }
    }

    private func portraitScoresContent(paneWidth: CGFloat) -> some View {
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
                loadingSkeletonContent(paneWidth: paneWidth)
            } else if !viewModel.rankedLiveGames.isEmpty {
                sectionHeader(
                    title: "LIVE NOW",
                    subtitle: "Ranked most to least exciting"
                )

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(viewModel.rankedLiveGames) { rankedGame in
                        gameCard(for: rankedGame, density: .standard)
                    }
                }

                scheduleOnlyContent(paneWidth: paneWidth)
            } else {
                emptyLiveAndScheduleContent(paneWidth: paneWidth)
            }
        }
    }

    // MARK: - Shared Schedule & Empty Sections

    private func loadingSkeletonContent(paneWidth: CGFloat) -> some View {
        let columnCount = paneWidth >= 600 ? 2 : 1
        let columns = Array(
            repeating: GridItem(.flexible(minimum: 260), spacing: 14, alignment: .top),
            count: columnCount
        )

        return VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                title: "LOADING LIVE SCORES",
                subtitle: "Fetching NBA, CFB, NFL & MLB"
            )

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(0..<4, id: \.self) { _ in
                    skeletonGameCard
                }
            }
        }
    }

    private func emptyLiveAndScheduleContent(paneWidth: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            emptyLiveBanner
            scheduleOnlyContent(paneWidth: paneWidth)
        }
    }

    private func scheduleOnlyContent(paneWidth: CGFloat) -> some View {
        let columnCount = paneWidth >= 600 ? 2 : 1
        let columns = Array(
            repeating: GridItem(.flexible(minimum: 260), spacing: 14, alignment: .top),
            count: columnCount
        )

        return VStack(alignment: .leading, spacing: 16) {
            if !viewModel.upcomingGames.isEmpty {
                sectionHeader(
                    title: "UPCOMING TODAY",
                    subtitle: "Sorted by your teams & start time"
                )

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(viewModel.upcomingGames) { rankedGame in
                        gameCard(for: rankedGame, density: .standard)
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
                        gameCard(for: rankedGame, density: .standard)
                    }
                }
            }
        }
    }

    private func gameCard(for rankedGame: RankedGame, density: CardDensity) -> some View {
        let game = rankedGame.game
        return GameCardView(
            rankedGame: rankedGame,
            isAwayFavorite: favoritesStore.isFavoriteCompetitor(game.awayTeam, league: game.league),
            isHomeFavorite: favoritesStore.isFavoriteCompetitor(game.homeTeam, league: game.league),
            isFavoriteGame: favoritesStore.isFavoriteGame(game),
            density: density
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

    // MARK: - Right Rail (Breaking News | Highlights)

    private var rightRailPane: some View {
        VStack(spacing: 0) {
            rightRailHeader

            Rectangle()
                .fill(ClutchTheme.subtleHairline)
                .frame(height: ClutchTheme.hairlineWidth)

            if railMode == .news {
                ScrollView {
                    newsListStack
                        .padding(.bottom, 20)
                }
                .refreshable {
                    await viewModel.refreshNews()
                }
            } else {
                highlightsFeedView
            }
        }
        .background(ClutchTheme.background)
    }

    private var rightRailHeader: some View {
        HStack(spacing: 8) {
            // Segmented OLED Pill: News | Highlights
            HStack(spacing: 2) {
                railModeButton(title: "News", icon: nil, mode: .news)
                railModeButton(title: "Highlights", icon: "play.fill", mode: .highlights)
            }
            .padding(3)
            .background(
                Capsule()
                    .fill(ClutchTheme.pillSurface)
                    .overlay(
                        Capsule()
                            .stroke(ClutchTheme.subtleHairline, lineWidth: ClutchTheme.hairlineWidth)
                    )
            )
            .fixedSize(horizontal: true, vertical: false)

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
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(0.4)
                    }
                    .foregroundStyle(showFavoriteNewsOnly ? ClutchTheme.favoriteGold : ClutchTheme.tertiaryText)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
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
                .fixedSize(horizontal: true, vertical: false)
            }

            Spacer(minLength: 4)

            if railMode == .news {
                if viewModel.isLoadingNews {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(ClutchTheme.tertiaryText)
                } else if let updated = viewModel.lastNewsUpdated {
                    Text(ClutchFormatters.updatedClockString(from: updated))
                        .font(.system(size: 10, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(ClutchTheme.tertiaryText)
                        .lineLimit(1)
                }
            } else {
                if viewModel.isLoadingHighlights {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(ClutchTheme.tertiaryText)
                } else {
                    Text("\(displayedHighlights.count) CLIPS")
                        .font(.system(size: 9.5, weight: .bold))
                        .monospacedDigit()
                        .tracking(0.5)
                        .foregroundStyle(ClutchTheme.tertiaryText)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func railModeButton(title: String, icon: String?, mode: RailMode) -> some View {
        let isSelected = railMode == mode
        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                railMode = mode
            }
        } label: {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 8.5, weight: .bold))
                }
                Text(title)
                    .font(.system(size: 11, weight: isSelected ? .bold : .medium))
            }
            .foregroundStyle(isSelected ? ClutchTheme.primaryText : ClutchTheme.tertiaryText)
            .padding(.horizontal, 10)
            .padding(.vertical, 4.5)
            .background(
                Capsule()
                    .fill(isSelected ? Color.white.opacity(0.14) : Color.clear)
            )
        }
        .buttonStyle(ClutchPressButtonStyle())
    }

    private var highlightsFeedView: some View {
        HighlightsFeedView(
            clips: displayedHighlights,
            isLoading: viewModel.isLoadingHighlights,
            errorMessage: viewModel.highlightsErrorMessage,
            showFavoriteOnly: showFavoriteNewsOnly,
            isDemoMode: favoritesStore.isDemoMode,
            favoritesStore: favoritesStore,
            playerController: highlightPlayer,
            isTheaterExpanded: isTheaterExpanded,
            onExpandTheater: {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isTheaterExpanded.toggle()
                }
            },
            onRefresh: {
                await viewModel.refreshHighlights(force: true)
            },
            onEnableDemoMode: {
                favoritesStore.isDemoMode = true
                viewModel.onDemoModeChanged()
            }
        )
    }

    // MARK: - In-App OLED Theater Overlay

    private var activeTheaterClip: HighlightClip? {
        if let current = highlightPlayer.currentClip,
           displayedHighlights.contains(where: { $0.id == current.id }) {
            return current
        }
        return displayedHighlights.first
    }

    private func theaterModeOverlay(for clip: HighlightClip) -> some View {
        let clips = displayedHighlights
        let activeIdx = clips.firstIndex(where: { $0.id == clip.id })
        let hasPrev = (activeIdx ?? 0) > 0
        let hasNext = activeIdx.map { $0 + 1 < clips.count } ?? false

        return VStack(spacing: 16) {
            // Theater Top Bar
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Text("HIGHLIGHTS THEATER")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(ClutchTheme.tertiaryText)

                    if let matchup = clip.matchupLabel, !matchup.isEmpty {
                        Text("· \(matchup)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ClutchTheme.secondaryText)
                    }
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isTheaterExpanded = false
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                        Text("Close")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(ClutchTheme.primaryText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(ClutchTheme.pillSurface)
                            .overlay(
                                Capsule()
                                    .stroke(ClutchTheme.hairline, lineWidth: ClutchTheme.hairlineWidth)
                            )
                    )
                }
                .buttonStyle(ClutchPressButtonStyle())
            }
            .padding(.horizontal, 28)
            .padding(.top, 18)

            Spacer(minLength: 0)

            // Large 16:9 In-App Player (same AVPlayerController — zero interruption)
            InAppHighlightPlayerView(
                controller: highlightPlayer,
                clip: clip,
                isTheaterMode: true,
                hasPrevious: hasPrev,
                hasNext: hasNext,
                onPrevious: {
                    if let idx = activeIdx, idx > 0 {
                        highlightPlayer.load(clip: clips[idx - 1], autoplay: true)
                    }
                },
                onNext: {
                    if let idx = activeIdx, idx + 1 < clips.count {
                        highlightPlayer.load(clip: clips[idx + 1], autoplay: true)
                    }
                },
                onToggleTheater: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isTheaterExpanded = false
                    }
                }
            )
            .frame(maxWidth: 960)
            .padding(.horizontal, 28)

            // Clip Title
            VStack(spacing: 4) {
                Text(clip.headline)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(ClutchTheme.primaryText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                if let desc = clip.description?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 13))
                        .foregroundStyle(ClutchTheme.secondaryText)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: 820)
            .padding(.horizontal, 28)

            Spacer(minLength: 0)

            // Quick Up-Next Queue Strip
            if clips.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(clips) { item in
                            let isCurrent = item.id == clip.id
                            Button {
                                highlightPlayer.load(clip: item, autoplay: true)
                            } label: {
                                HStack(spacing: 8) {
                                    Text(item.league.displayName)
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(Color(hex: item.league.accentColorHex, fallback: .white))
                                    Text(item.headline)
                                        .font(.system(size: 12, weight: isCurrent ? .bold : .medium))
                                        .foregroundStyle(isCurrent ? ClutchTheme.primaryText : ClutchTheme.secondaryText)
                                        .lineLimit(1)
                                    Text(item.formattedDuration)
                                        .font(.system(size: 10, weight: .semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(ClutchTheme.tertiaryText)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .frame(maxWidth: 280)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(isCurrent ? Color.white.opacity(0.12) : ClutchTheme.cardSurface)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                .stroke(
                                                    isCurrent ? Color.white.opacity(0.40) : ClutchTheme.hairline,
                                                    lineWidth: ClutchTheme.hairlineWidth
                                                )
                                        )
                                )
                            }
                            .buttonStyle(ClutchPressButtonStyle())
                        }
                    }
                    .padding(.horizontal, 28)
                }
                .padding(.bottom, 20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.97).ignoresSafeArea())
    }

    // MARK: - Breaking News List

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
