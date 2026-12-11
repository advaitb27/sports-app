import SwiftUI

struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var favoritesStore: FavoritesStore
    let onDemoModeChanged: () -> Void

    @State private var editingLeague: League? = nil
    @State private var showingClearConfirmation = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    demoModeSection
                    favoritesSection
                    aboutSection
                }
                .padding(20)
            }
            .background(ClutchTheme.background.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ClutchTheme.primaryText)
                }
            }
            .toolbarBackground(ClutchTheme.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(item: $editingLeague) { league in
            OnboardingView(
                favoritesStore: favoritesStore,
                isFromSettings: true,
                initialLeague: league
            )
        }
        .alert("Clear All Favorite Teams?", isPresented: $showingClearConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Clear All", role: .destructive) {
                favoritesStore.clearAll()
            }
        } message: {
            Text("This removes all saved NBA, CFB, NFL, and MLB favorite teams.")
        }
    }

    // MARK: - Demo Mode

    private var demoModeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("DATA SOURCE")

            VStack(alignment: .leading, spacing: 10) {
                Toggle(isOn: $favoritesStore.isDemoMode) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text("Demo Mode")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(ClutchTheme.primaryText)

                            if favoritesStore.isDemoMode {
                                Text("ACTIVE")
                                    .font(.system(size: 9, weight: .bold))
                                    .tracking(0.6)
                                    .foregroundStyle(ClutchTheme.demoPurple)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        Capsule()
                                            .fill(ClutchTheme.demoPurple.opacity(0.18))
                                    )
                            }
                        }

                        Text("Load realistic live thrillers, MLB bases-loaded situations, CFB red-zone alerts, and breaking news offline.")
                            .font(.system(size: 12))
                            .foregroundStyle(ClutchTheme.secondaryText)
                    }
                }
                .tint(ClutchTheme.demoPurple)
                .onChange(of: favoritesStore.isDemoMode) { _, _ in
                    onDemoModeChanged()
                }
            }
            .padding(14)
            .background(cardBackground)
        }
    }

    // MARK: - Favorite Teams

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("FAVORITE TEAMS")

            VStack(spacing: 0) {
                ForEach(Array(League.allCases.enumerated()), id: \.element.id) { index, league in
                    let teams = favoritesStore.favoriteTeams(for: league)
                    let accent = Color(hex: league.accentColorHex, fallback: .white)

                    Button {
                        editingLeague = league
                    } label: {
                        HStack(spacing: 10) {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(accent)
                                    .frame(width: 7, height: 7)
                                Text(league.fullName)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(ClutchTheme.primaryText)
                            }

                            Spacer(minLength: 8)

                            Text(favoriteSummary(for: teams))
                                .font(.system(size: 12, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(teams.isEmpty ? ClutchTheme.tertiaryText : ClutchTheme.favoriteGold)
                                .lineLimit(1)

                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(ClutchTheme.tertiaryText)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ClutchRowButtonStyle())

                    if index < League.allCases.count - 1 {
                        Rectangle()
                            .fill(ClutchTheme.subtleHairline)
                            .frame(height: ClutchTheme.hairlineWidth)
                            .padding(.leading, 14)
                    }
                }

                Rectangle()
                    .fill(ClutchTheme.hairline)
                    .frame(height: ClutchTheme.hairlineWidth)

                Button {
                    editingLeague = .nba
                } label: {
                    HStack {
                        Label("Manage Favorite Teams", systemImage: "star.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ClutchTheme.primaryText)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ClutchTheme.tertiaryText)
                    }
                    .padding(14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(ClutchRowButtonStyle())

                if !favoritesStore.favoriteTeamIDs.isEmpty {
                    Rectangle()
                        .fill(ClutchTheme.subtleHairline)
                        .frame(height: ClutchTheme.hairlineWidth)

                    Button {
                        showingClearConfirmation = true
                    } label: {
                        HStack {
                            Text("Clear All Favorites")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(ClutchTheme.liveRed)
                            Spacer()
                        }
                        .padding(14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ClutchRowButtonStyle())
                }
            }
            .background(cardBackground)
        }
    }

    private func favoriteSummary(for teams: [Team]) -> String {
        guard !teams.isEmpty else { return "None" }
        let shown = teams.prefix(3).map(\.abbreviation).joined(separator: ", ")
        if teams.count > 3 {
            return "\(shown) +\(teams.count - 3)"
        }
        return shown
    }

    // MARK: - About

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("LIVE ENGINE")

            VStack(alignment: .leading, spacing: 8) {
                infoRow(title: "Scoreboard Cadence", value: "Every 15s (active)")
                Rectangle()
                    .fill(ClutchTheme.subtleHairline)
                    .frame(height: ClutchTheme.hairlineWidth)
                infoRow(title: "Breaking News Cadence", value: "Every 60s (active)")
                Rectangle()
                    .fill(ClutchTheme.subtleHairline)
                    .frame(height: ClutchTheme.hairlineWidth)
                infoRow(title: "National TV Routing", value: "Allowlisted national feeds only")
            }
            .padding(14)
            .background(cardBackground)
        }
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ClutchTheme.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(ClutchTheme.primaryText)
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .bold))
            .tracking(1.0)
            .foregroundStyle(ClutchTheme.tertiaryText)
            .padding(.horizontal, 2)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: ClutchTheme.cardCornerRadius, style: .continuous)
            .fill(ClutchTheme.cardSurface)
            .overlay(
                RoundedRectangle(cornerRadius: ClutchTheme.cardCornerRadius, style: .continuous)
                    .stroke(ClutchTheme.hairline, lineWidth: ClutchTheme.hairlineWidth)
            )
    }
}
