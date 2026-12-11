import SwiftUI

struct HighlightsFeedView: View {
    let clips: [HighlightClip]
    let isLoading: Bool
    let errorMessage: String?
    let showFavoriteOnly: Bool
    let isDemoMode: Bool
    let favoritesStore: FavoritesStore
    let playerController: HighlightPlayerController
    let isTheaterExpanded: Bool
    let onExpandTheater: () -> Void
    let onRefresh: () async -> Void
    let onEnableDemoMode: () -> Void

    private var activeClip: HighlightClip? {
        if let current = playerController.currentClip,
           clips.contains(where: { $0.id == current.id }) {
            return current
        }
        return clips.first
    }

    private var activeIndex: Int? {
        guard let activeClip else { return nil }
        return clips.firstIndex(where: { $0.id == activeClip.id })
    }

    private var hasPrevious: Bool {
        guard let index = activeIndex else { return false }
        return index > 0
    }

    private var hasNext: Bool {
        guard let index = activeIndex else { return false }
        return index + 1 < clips.count
    }

    var body: some View {
        VStack(spacing: 0) {
            if let errorMessage {
                highlightsErrorBanner(message: errorMessage)
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
            }

            if let clip = activeClip {
                activePlayerSection(for: clip)
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
                    .padding(.bottom, 10)

                Rectangle()
                    .fill(ClutchTheme.subtleHairline)
                    .frame(height: ClutchTheme.hairlineWidth)
            }

            ScrollView {
                LazyVStack(spacing: 0) {
                    if clips.isEmpty {
                        emptyHighlightsState
                    } else {
                        ForEach(Array(clips.enumerated()), id: \.element.id) { index, clip in
                            HighlightClipRowView(
                                clip: clip,
                                isPlayingNow: activeClip?.id == clip.id,
                                isFavoriteRelated: favoritesStore.mentionsFavoriteTeam(clip),
                                onTap: {
                                    playerController.load(clip: clip, autoplay: true)
                                }
                            )

                            if index < clips.count - 1 {
                                Rectangle()
                                    .fill(ClutchTheme.subtleHairline)
                                    .frame(height: ClutchTheme.hairlineWidth)
                                    .padding(.horizontal, 12)
                            }
                        }
                    }
                }
                .padding(.bottom, 20)
            }
            .refreshable {
                await onRefresh()
            }
        }
        .background(ClutchTheme.background)
        .onAppear {
            wireAutoAdvance()
            syncInitialClipIfNeeded()
        }
        .onChange(of: clips.map(\.id)) { _, _ in
            wireAutoAdvance()
            syncInitialClipIfNeeded()
        }
    }

    // MARK: - Active Inline Player Section

    private func activePlayerSection(for clip: HighlightClip) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if isTheaterExpanded {
                Button {
                    onExpandTheater()
                } label: {
                    HStack(spacing: 8) {
                        PulsingLiveDot(color: ClutchTheme.liveRed, size: 6)
                        Text("Playing in Theater Mode")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ClutchTheme.primaryText)
                        Spacer()
                        Image(systemName: "arrow.down.right.and.arrow.up.left")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ClutchTheme.secondaryText)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(ClutchTheme.cardSurface)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(ClutchTheme.hairline, lineWidth: ClutchTheme.hairlineWidth)
                            )
                    )
                }
                .buttonStyle(ClutchPressButtonStyle())
            } else {
                InAppHighlightPlayerView(
                    controller: playerController,
                    clip: clip,
                    isTheaterMode: false,
                    hasPrevious: hasPrevious,
                    hasNext: hasNext,
                    onPrevious: playPreviousClip,
                    onNext: playNextClip,
                    onToggleTheater: onExpandTheater
                )
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    if clip.isFromLiveGame {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(ClutchTheme.liveRed)
                                .frame(width: 5, height: 5)
                            Text("LIVE CLIP")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.6)
                                .foregroundStyle(ClutchTheme.liveRed)
                        }
                    }

                    if let matchup = clip.matchupLabel, !matchup.isEmpty {
                        Text(matchup)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(ClutchTheme.secondaryText)
                    }

                    Spacer(minLength: 4)

                    if let publishedAt = clip.publishedAt {
                        Text(ClutchFormatters.relativeTimeString(from: publishedAt))
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(ClutchTheme.tertiaryText)
                    }
                }

                Text(clip.headline)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ClutchTheme.primaryText)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 2)
        }
    }

    // MARK: - Empty & Error States

    private var emptyHighlightsState: some View {
        VStack(spacing: 10) {
            if isLoading {
                ProgressView()
                    .tint(ClutchTheme.secondaryText)
                Text("Loading Live Highlights...")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ClutchTheme.secondaryText)
            } else {
                Image(systemName: "play.rectangle.on.rectangle")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(ClutchTheme.tertiaryText)

                Text(showFavoriteOnly ? "No Highlights for Your Teams Yet" : "No Live Highlights Yet")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ClutchTheme.secondaryText)

                Text(
                    showFavoriteOnly
                        ? "Switch off My Teams or pull to refresh."
                        : "Game clips across NBA, CFB, NFL, and MLB appear here automatically."
                )
                .font(.system(size: 12))
                .foregroundStyle(ClutchTheme.tertiaryText)
                .multilineTextAlignment(.center)

                if !isDemoMode && !showFavoriteOnly {
                    Button {
                        onEnableDemoMode()
                    } label: {
                        Text("Try Demo Highlights")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ClutchTheme.primaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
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
                    .padding(.top, 4)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
        .padding(.horizontal, 18)
    }

    private func highlightsErrorBanner(message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ClutchTheme.redZoneAmber)

            Text(message)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(ClutchTheme.secondaryText)
                .lineLimit(2)

            Spacer(minLength: 4)

            Button("Retry") {
                Task { await onRefresh() }
            }
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(ClutchTheme.primaryText)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(ClutchTheme.pillSurface)
                    .overlay(
                        Capsule()
                            .stroke(ClutchTheme.hairline, lineWidth: ClutchTheme.hairlineWidth)
                    )
            )
            .buttonStyle(ClutchPressButtonStyle())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(ClutchTheme.redZoneAmber.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(ClutchTheme.redZoneAmber.opacity(0.28), lineWidth: ClutchTheme.hairlineWidth)
                )
        )
    }

    // MARK: - Playback Queue Helpers

    private func syncInitialClipIfNeeded() {
        guard let first = clips.first else { return }
        if let current = playerController.currentClip,
           clips.contains(where: { $0.id == current.id }) {
            return
        }
        playerController.load(clip: first, autoplay: true)
    }

    private func wireAutoAdvance() {
        playerController.onClipFinished = {
            playNextClip()
        }
    }

    private func playPreviousClip() {
        guard let index = activeIndex, index > 0 else { return }
        playerController.load(clip: clips[index - 1], autoplay: true)
    }

    private func playNextClip() {
        guard let index = activeIndex, index + 1 < clips.count else { return }
        playerController.load(clip: clips[index + 1], autoplay: true)
    }
}

// MARK: - Individual Highlight Row

private struct HighlightClipRowView: View {
    let clip: HighlightClip
    let isPlayingNow: Bool
    let isFavoriteRelated: Bool
    let onTap: () -> Void

    private var leagueAccent: Color {
        Color(hex: clip.league.accentColorHex, fallback: .white)
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 10) {
                // 16:9 Thumbnail with Duration Badge
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(ClutchTheme.cardElevatedSurface)

                    if let thumbURL = clip.thumbnailURL {
                        AsyncImage(url: thumbURL) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()
                            case .empty, .failure:
                                thumbnailFallback
                            @unknown default:
                                thumbnailFallback
                            }
                        }
                    } else {
                        thumbnailFallback
                    }

                    if isPlayingNow {
                        Color.black.opacity(0.45)
                            .overlay(
                                Image(systemName: "waveform")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                            )
                    }

                    Text(clip.formattedDuration)
                        .font(.system(size: 9, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.black.opacity(0.78))
                        )
                        .padding(4)
                }
                .frame(width: 96, height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(
                            isPlayingNow ? Color.white.opacity(0.45) : ClutchTheme.subtleHairline,
                            lineWidth: ClutchTheme.hairlineWidth
                        )
                )

                // Metadata & Headline
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Text(clip.league.displayName)
                            .font(.system(size: 8.5, weight: .bold))
                            .tracking(0.6)
                            .foregroundStyle(leagueAccent)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(leagueAccent.opacity(0.14))
                            )

                        if isPlayingNow {
                            Text("NOW PLAYING")
                                .font(.system(size: 8.5, weight: .bold))
                                .tracking(0.5)
                                .foregroundStyle(ClutchTheme.primaryText)
                        } else if isFavoriteRelated {
                            HStack(spacing: 2) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 7.5))
                                Text("YOUR TEAM")
                                    .font(.system(size: 8.5, weight: .bold))
                                    .tracking(0.4)
                            }
                            .foregroundStyle(ClutchTheme.favoriteGold)
                        } else if clip.isFromLiveGame {
                            Circle()
                                .fill(ClutchTheme.liveRed)
                                .frame(width: 4.5, height: 4.5)
                        }

                        Spacer(minLength: 2)

                        if let matchup = clip.matchupLabel, !matchup.isEmpty {
                            Text(matchup)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(ClutchTheme.tertiaryText)
                                .lineLimit(1)
                        }
                    }

                    Text(clip.headline)
                        .font(.system(size: 12.5, weight: isPlayingNow ? .bold : .semibold))
                        .foregroundStyle(isPlayingNow ? ClutchTheme.primaryText : ClutchTheme.primaryText.opacity(0.92))
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isPlayingNow ? Color.white.opacity(0.05) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(ClutchRowButtonStyle())
    }

    private var thumbnailFallback: some View {
        ZStack {
            ClutchTheme.cardElevatedSurface
            Image(systemName: "play.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ClutchTheme.tertiaryText)
        }
    }
}
