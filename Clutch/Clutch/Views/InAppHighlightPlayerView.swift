import SwiftUI
import Observation
#if canImport(AVFoundation)
import AVFoundation
#endif
#if canImport(UIKit)
import UIKit
#endif

// MARK: - In-App AVPlayer Controller

@MainActor
@Observable
final class HighlightPlayerController {
    #if canImport(AVFoundation)
    let player: AVPlayer
    private var timeObserverToken: Any?
    private var statusObservation: NSKeyValueObservation?
    private var timeControlObservation: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?
    #endif

    var currentClip: HighlightClip? = nil
    var isPlaying: Bool = false
    var isBuffering: Bool = false
    var isMuted: Bool = false
    var currentTime: Double = 0
    var duration: Double = 0
    var playbackError: String? = nil
    var isScrubbing: Bool = false

    var onClipFinished: (() -> Void)? = nil

    init() {
        #if canImport(AVFoundation)
        let avPlayer = AVPlayer()
        avPlayer.automaticallyWaitsToMinimizeStalling = true
        avPlayer.actionAtItemEnd = .pause
        self.player = avPlayer
        #endif
    }

    func load(clip: HighlightClip, autoplay: Bool = true) {
        if currentClip?.id == clip.id, playbackError == nil {
            if autoplay && !isPlaying {
                play()
            }
            return
        }

        #if canImport(AVFoundation)
        configureAudioSession()
        clearItemObservers()

        let item = AVPlayerItem(url: clip.videoURL)
        item.preferredForwardBufferDuration = 4.0

        currentClip = clip
        currentTime = 0
        duration = Double(max(clip.durationSeconds, 0))
        playbackError = nil
        isBuffering = true

        player.replaceCurrentItem(with: item)
        player.isMuted = isMuted
        attachObservers(for: item)

        if autoplay {
            player.play()
            isPlaying = true
        } else {
            player.pause()
            isPlaying = false
        }
        #else
        currentClip = clip
        duration = Double(max(clip.durationSeconds, 0))
        #endif
    }

    func retryCurrentClip() {
        guard let clip = currentClip else { return }
        currentClip = nil
        load(clip: clip, autoplay: true)
    }

    func play() {
        #if canImport(AVFoundation)
        configureAudioSession()
        if duration > 0 && currentTime >= duration - 0.25 {
            seek(to: 0)
        }
        player.play()
        isPlaying = true
        #endif
    }

    func pause() {
        #if canImport(AVFoundation)
        player.pause()
        isPlaying = false
        #endif
    }

    func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func toggleMute() {
        isMuted.toggle()
        #if canImport(AVFoundation)
        player.isMuted = isMuted
        #endif
    }

    func skip(by delta: Double) {
        let upper = max(duration, currentTime + max(delta, 0))
        let target = min(max(currentTime + delta, 0), upper)
        seek(to: target)
    }

    func seek(to seconds: Double) {
        #if canImport(AVFoundation)
        let clamped = max(0, seconds)
        let cmTime = CMTime(seconds: clamped, preferredTimescale: 600)
        currentTime = clamped
        player.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: .zero)
        #endif
    }

    func stopAndCleanup() {
        #if canImport(AVFoundation)
        player.pause()
        if let token = timeObserverToken {
            player.removeTimeObserver(token)
            timeObserverToken = nil
        }
        timeControlObservation?.invalidate()
        timeControlObservation = nil
        clearItemObservers()
        player.replaceCurrentItem(with: nil)
        #endif
        isPlaying = false
        isBuffering = false
        currentTime = 0
        duration = 0
        playbackError = nil
        currentClip = nil
    }

    #if canImport(AVFoundation)
    private func configureAudioSession() {
        #if canImport(UIKit)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback, options: [])
        try? session.setActive(true)
        #endif
    }

    private func clearItemObservers() {
        statusObservation?.invalidate()
        statusObservation = nil
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
    }

    private func attachObservers(for item: AVPlayerItem) {
        if timeObserverToken == nil {
            let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
            timeObserverToken = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
                Task { @MainActor [weak self] in
                    guard let self, !self.isScrubbing else { return }
                    let secs = time.seconds
                    if secs.isFinite && secs >= 0 {
                        self.currentTime = secs
                    }
                    if let itemDuration = self.player.currentItem?.duration.seconds,
                       itemDuration.isFinite,
                       itemDuration > 0 {
                        self.duration = itemDuration
                    }
                }
            }
        }

        if timeControlObservation == nil {
            timeControlObservation = player.observe(\.timeControlStatus, options: [.initial, .new]) { [weak self] player, _ in
                let status = player.timeControlStatus
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    switch status {
                    case .waitingToPlayAtSpecifiedRate:
                        self.isBuffering = true
                    case .playing:
                        self.isBuffering = false
                        self.isPlaying = true
                    case .paused:
                        self.isBuffering = false
                        self.isPlaying = false
                    @unknown default:
                        break
                    }
                }
            }
        }

        statusObservation = item.observe(\.status, options: [.initial, .new]) { [weak self] observedItem, _ in
            let status = observedItem.status
            let errorMessage = observedItem.error?.localizedDescription
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch status {
                case .readyToPlay:
                    self.playbackError = nil
                    if observedItem.duration.seconds.isFinite && observedItem.duration.seconds > 0 {
                        self.duration = observedItem.duration.seconds
                    }
                    if self.player.timeControlStatus == .playing {
                        self.isBuffering = false
                    }
                case .failed:
                    self.isBuffering = false
                    self.isPlaying = false
                    self.playbackError = errorMessage ?? "Unable to play highlight stream."
                case .unknown:
                    break
                @unknown default:
                    break
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isPlaying = false
                self.onClipFinished?()
            }
        }
    }
    #endif
}

// MARK: - Native AVPlayerLayer Surface

#if canImport(AVFoundation) && canImport(UIKit)
private struct AVPlayerLayerSurfaceView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerContainerUIView {
        let view = PlayerContainerUIView()
        view.backgroundColor = .black
        view.playerLayer?.videoGravity = .resizeAspect
        view.playerLayer?.player = player
        return view
    }

    func updateUIView(_ uiView: PlayerContainerUIView, context: Context) {
        if uiView.playerLayer?.player !== player {
            uiView.playerLayer?.player = player
        }
    }
}

private final class PlayerContainerUIView: UIView {
    override static var layerClass: AnyClass {
        AVPlayerLayer.self
    }

    var playerLayer: AVPlayerLayer? {
        layer as? AVPlayerLayer
    }
}
#endif

// MARK: - Minimal OLED In-App Video Player View

struct InAppHighlightPlayerView: View {
    let controller: HighlightPlayerController
    let clip: HighlightClip
    let isTheaterMode: Bool
    let hasPrevious: Bool
    let hasNext: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onToggleTheater: () -> Void

    @State private var showControls: Bool = true
    @State private var hideControlsTask: Task<Void, Never>? = nil

    private var leagueAccent: Color {
        Color(hex: clip.league.accentColorHex, fallback: .white)
    }

    private var sliderUpperBound: Double {
        max(controller.duration, Double(max(clip.durationSeconds, 1)), 1.0)
    }

    var body: some View {
        ZStack {
            Color.black

            // Thumbnail backdrop while first frame buffers
            if controller.isBuffering || controller.currentTime < 0.05,
               let thumbURL = clip.thumbnailURL {
                AsyncImage(url: thumbURL) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .opacity(0.45)
                    }
                }
            }

            // Native AVPlayerLayer
            #if canImport(AVFoundation) && canImport(UIKit)
            AVPlayerLayerSurfaceView(player: controller.player)
            #endif

            // Tap surface to toggle controls
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        showControls.toggle()
                    }
                    scheduleControlsAutoHide()
                }

            // Buffering indicator
            if controller.isBuffering && controller.playbackError == nil {
                ProgressView()
                    .controlSize(isTheaterMode ? .large : .regular)
                    .tint(.white)
                    .padding(14)
                    .background(
                        Circle()
                            .fill(Color.black.opacity(0.65))
                    )
            }

            // Playback error overlay
            if let errorMessage = controller.playbackError {
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: isTheaterMode ? 24 : 18))
                        .foregroundStyle(ClutchTheme.redZoneAmber)

                    Text(errorMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(ClutchTheme.secondaryText)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 16)

                    Button("Retry") {
                        controller.retryCurrentClip()
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white))
                    .buttonStyle(ClutchPressButtonStyle())
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.82))
            }

            // Minimal OLED Overlay Controls
            if showControls && controller.playbackError == nil {
                controlsOverlay
                    .transition(.opacity)
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: isTheaterMode ? 16 : 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isTheaterMode ? 16 : 11, style: .continuous)
                .stroke(ClutchTheme.hairline, lineWidth: ClutchTheme.hairlineWidth)
        )
        .onAppear {
            scheduleControlsAutoHide()
        }
        .onDisappear {
            hideControlsTask?.cancel()
            hideControlsTask = nil
        }
        .onChange(of: controller.isPlaying) { _, _ in
            scheduleControlsAutoHide()
        }
        .onChange(of: clip.id) { _, _ in
            showControls = true
            scheduleControlsAutoHide()
        }
    }

    private var controlsOverlay: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 8) {
                Text(clip.league.displayName)
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(leagueAccent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2.5)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.black.opacity(0.70))
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(leagueAccent.opacity(0.45), lineWidth: 0.75)
                            )
                    )

                if let matchup = clip.matchupLabel, !matchup.isEmpty {
                    Text(matchup)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ClutchTheme.primaryText)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    controller.toggleMute()
                    scheduleControlsAutoHide()
                } label: {
                    Image(systemName: controller.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: isTheaterMode ? 13 : 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: isTheaterMode ? 32 : 26, height: isTheaterMode ? 32 : 26)
                        .background(Circle().fill(Color.black.opacity(0.65)))
                }
                .buttonStyle(ClutchPressButtonStyle())
                .accessibilityLabel(controller.isMuted ? "Unmute" : "Mute")

                Button {
                    onToggleTheater()
                } label: {
                    Image(
                        systemName: isTheaterMode
                            ? "arrow.down.right.and.arrow.up.left"
                            : "arrow.up.left.and.arrow.down.right"
                    )
                    .font(.system(size: isTheaterMode ? 13 : 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: isTheaterMode ? 32 : 26, height: isTheaterMode ? 32 : 26)
                    .background(Circle().fill(Color.black.opacity(0.65)))
                }
                .buttonStyle(ClutchPressButtonStyle())
                .accessibilityLabel(isTheaterMode ? "Exit Theater Mode" : "Expand to Theater Mode")
            }
            .padding(.horizontal, isTheaterMode ? 16 : 10)
            .padding(.top, isTheaterMode ? 14 : 9)

            Spacer(minLength: 0)

            // Center transport buttons
            HStack(spacing: isTheaterMode ? 28 : 16) {
                Button {
                    onPrevious()
                    scheduleControlsAutoHide()
                } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: isTheaterMode ? 18 : 13, weight: .semibold))
                        .foregroundStyle(hasPrevious ? .white : Color.white.opacity(0.30))
                        .frame(width: isTheaterMode ? 38 : 28, height: isTheaterMode ? 38 : 28)
                }
                .buttonStyle(ClutchPressButtonStyle())
                .disabled(!hasPrevious)
                .accessibilityLabel("Previous clip")

                Button {
                    controller.skip(by: -10)
                    scheduleControlsAutoHide()
                } label: {
                    Image(systemName: "gobackward.10")
                        .font(.system(size: isTheaterMode ? 20 : 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: isTheaterMode ? 40 : 30, height: isTheaterMode ? 40 : 30)
                }
                .buttonStyle(ClutchPressButtonStyle())
                .accessibilityLabel("Skip back 10 seconds")

                Button {
                    controller.togglePlayPause()
                    scheduleControlsAutoHide()
                } label: {
                    Image(systemName: controller.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: isTheaterMode ? 24 : 17, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: isTheaterMode ? 54 : 40, height: isTheaterMode ? 54 : 40)
                        .background(Circle().fill(Color.white))
                }
                .buttonStyle(ClutchPressButtonStyle())
                .accessibilityLabel(controller.isPlaying ? "Pause" : "Play")

                Button {
                    controller.skip(by: 10)
                    scheduleControlsAutoHide()
                } label: {
                    Image(systemName: "goforward.10")
                        .font(.system(size: isTheaterMode ? 20 : 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: isTheaterMode ? 40 : 30, height: isTheaterMode ? 40 : 30)
                }
                .buttonStyle(ClutchPressButtonStyle())
                .accessibilityLabel("Skip forward 10 seconds")

                Button {
                    onNext()
                    scheduleControlsAutoHide()
                } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: isTheaterMode ? 18 : 13, weight: .semibold))
                        .foregroundStyle(hasNext ? .white : Color.white.opacity(0.30))
                        .frame(width: isTheaterMode ? 38 : 28, height: isTheaterMode ? 38 : 28)
                }
                .buttonStyle(ClutchPressButtonStyle())
                .disabled(!hasNext)
                .accessibilityLabel("Next clip")
            }

            Spacer(minLength: 0)

            // Bottom scrubber bar
            HStack(spacing: 8) {
                Text(formatTime(controller.currentTime))
                    .font(.system(size: isTheaterMode ? 11 : 10, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: true, vertical: false)

                Slider(
                    value: Binding(
                        get: { min(controller.currentTime, sliderUpperBound) },
                        set: { newValue in
                            controller.currentTime = newValue
                        }
                    ),
                    in: 0...sliderUpperBound,
                    onEditingChanged: { editing in
                        controller.isScrubbing = editing
                        if !editing {
                            controller.seek(to: controller.currentTime)
                            scheduleControlsAutoHide()
                        } else {
                            hideControlsTask?.cancel()
                        }
                    }
                )
                .tint(.white)

                Text(formatTime(sliderUpperBound))
                    .font(.system(size: isTheaterMode ? 11 : 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(ClutchTheme.secondaryText)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, isTheaterMode ? 16 : 10)
            .padding(.bottom, isTheaterMode ? 12 : 7)
        }
        .background(
            LinearGradient(
                stops: [
                    .init(color: Color.black.opacity(0.68), location: 0.0),
                    .init(color: Color.black.opacity(0.22), location: 0.35),
                    .init(color: Color.black.opacity(0.22), location: 0.65),
                    .init(color: Color.black.opacity(0.78), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private func scheduleControlsAutoHide() {
        hideControlsTask?.cancel()
        guard showControls, controller.isPlaying, !controller.isScrubbing else { return }
        hideControlsTask = Task {
            try? await Task.sleep(for: .seconds(3.2))
            guard !Task.isCancelled else { return }
            if controller.isPlaying && !controller.isScrubbing {
                withAnimation(.easeInOut(duration: 0.22)) {
                    showControls = false
                }
            }
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        let mins = total / 60
        let secs = total % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
