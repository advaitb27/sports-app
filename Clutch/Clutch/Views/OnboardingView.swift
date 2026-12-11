import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    let favoritesStore: FavoritesStore
    let isFromSettings: Bool

    private static let leagues: [League] = [.nba, .cfb, .nfl, .mlb]

    @State private var currentStepIndex: Int
    @State private var searchText: String = ""

    init(
        favoritesStore: FavoritesStore,
        isFromSettings: Bool = false,
        initialLeague: League = .nba
    ) {
        self.favoritesStore = favoritesStore
        self.isFromSettings = isFromSettings
        let startIndex = Self.leagues.firstIndex(of: initialLeague) ?? 0
        _currentStepIndex = State(initialValue: startIndex)
    }

    private var currentLeague: League {
        let safeIndex = min(max(currentStepIndex, 0), Self.leagues.count - 1)
        return Self.leagues[safeIndex]
    }

    private var isLastStep: Bool {
        currentStepIndex >= Self.leagues.count - 1
    }

    private var matchingTeams: [Team] {
        TeamDirectory.teams(for: currentLeague, query: searchText)
    }

    private var selectedTeamsInCurrentLeague: [Team] {
        favoritesStore.favoriteTeams(for: currentLeague)
    }

    private let gridColumns: [GridItem] = [
        GridItem(.adaptive(minimum: 195, maximum: 280), spacing: 10)
    ]

    var body: some View {
        VStack(spacing: 0) {
            topHeader

            Rectangle()
                .fill(ClutchTheme.hairline)
                .frame(height: ClutchTheme.hairlineWidth)

            VStack(spacing: 10) {
                searchBar

                if !selectedTeamsInCurrentLeague.isEmpty {
                    selectedTeamsStrip
                }
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 14)

            teamGridScrollView

            Rectangle()
                .fill(ClutchTheme.hairline)
                .frame(height: ClutchTheme.hairlineWidth)

            bottomActionBar
        }
        .background(ClutchTheme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    // MARK: - Header

    private var topHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                HStack(spacing: 10) {
                    Text("CLUTCH")
                        .font(.system(size: 14, weight: .black))
                        .tracking(3.0)
                        .foregroundStyle(ClutchTheme.primaryText)

                    Text("STEP \(currentStepIndex + 1) OF \(Self.leagues.count)")
                        .font(.system(size: 11, weight: .semibold))
                        .monospacedDigit()
                        .tracking(0.8)
                        .foregroundStyle(ClutchTheme.tertiaryText)
                }

                Spacer()

                if isFromSettings {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ClutchTheme.primaryText)
                    .buttonStyle(ClutchPressButtonStyle())
                } else {
                    Button(isLastStep ? "Skip" : "Skip \(currentLeague.displayName)") {
                        advanceOrFinish()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(ClutchTheme.secondaryText)
                    .buttonStyle(ClutchPressButtonStyle())
                }
            }

            // Progress Bar & League Switcher
            HStack(spacing: 8) {
                ForEach(Array(Self.leagues.enumerated()), id: \.element.id) { index, league in
                    let accent = Color(hex: league.accentColorHex, fallback: .white)
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            currentStepIndex = index
                            searchText = ""
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Capsule()
                                .fill(
                                    index <= currentStepIndex
                                        ? accent
                                        : Color.white.opacity(0.12)
                                )
                                .frame(height: 3)

                            HStack(spacing: 4) {
                                Text(league.displayName)
                                    .font(.system(size: 11, weight: index == currentStepIndex ? .bold : .medium))
                                    .foregroundStyle(
                                        index == currentStepIndex
                                            ? ClutchTheme.primaryText
                                            : ClutchTheme.tertiaryText
                                    )

                                let count = favoritesStore.favoriteCount(for: league)
                                if count > 0 {
                                    Text("\(count)")
                                        .font(.system(size: 10, weight: .bold))
                                        .monospacedDigit()
                                        .foregroundStyle(ClutchTheme.favoriteGold)
                                }
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Follow Your \(currentLeague.fullName) Teams")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(ClutchTheme.primaryText)

                    Text("Pick one or more teams to boost their games and breaking news, or skip any league.")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(ClutchTheme.secondaryText)
                }

                Spacer(minLength: 12)

                let leagueCount = selectedTeamsInCurrentLeague.count
                Text("\(leagueCount) selected")
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(leagueCount > 0 ? ClutchTheme.favoriteGold : ClutchTheme.tertiaryText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(ClutchTheme.pillSurface)
                            .overlay(
                                Capsule()
                                    .stroke(
                                        leagueCount > 0 ? ClutchTheme.favoriteHairline : ClutchTheme.hairline,
                                        lineWidth: ClutchTheme.hairlineWidth
                                    )
                            )
                    )
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 20)
        .padding(.bottom, 16)
    }

    // MARK: - Search Bar & Selected Chips

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ClutchTheme.tertiaryText)

            TextField(
                "Search \(currentLeague.fullName) teams or conferences...",
                text: $searchText
            )
            .font(.system(size: 14))
            .foregroundStyle(ClutchTheme.primaryText)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(ClutchTheme.tertiaryText)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(ClutchTheme.cardSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(ClutchTheme.hairline, lineWidth: ClutchTheme.hairlineWidth)
                )
        )
    }

    private var selectedTeamsStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(selectedTeamsInCurrentLeague) { team in
                    Button {
                        withAnimation(.easeInOut(duration: 0.14)) {
                            favoritesStore.toggle(team: team)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text(team.abbreviation)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(ClutchTheme.favoriteGold)
                            Image(systemName: "xmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(ClutchTheme.tertiaryText)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(ClutchTheme.favoriteGold.opacity(0.12))
                                .overlay(
                                    Capsule()
                                        .stroke(ClutchTheme.favoriteHairline, lineWidth: ClutchTheme.hairlineWidth)
                                )
                        )
                    }
                    .buttonStyle(ClutchPressButtonStyle())
                    .accessibilityLabel("Remove \(team.name)")
                }
            }
        }
    }

    // MARK: - Team Grid

    private var teamGridScrollView: some View {
        ScrollView {
            if matchingTeams.isEmpty {
                VStack(spacing: 8) {
                    Text("No teams match \"\(searchText)\"")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(ClutchTheme.secondaryText)
                    Text("Try searching by city, school, nickname, or conference.")
                        .font(.system(size: 13))
                        .foregroundStyle(ClutchTheme.tertiaryText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
            } else {
                LazyVGrid(columns: gridColumns, spacing: 10) {
                    ForEach(matchingTeams) { team in
                        teamTile(team)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
        }
    }

    private func teamTile(_ team: Team) -> some View {
        let isSelected = favoritesStore.isFavorite(teamId: team.id)

        return Button {
            withAnimation(.easeInOut(duration: 0.14)) {
                favoritesStore.toggle(team: team)
            }
        } label: {
            HStack(spacing: 11) {
                TeamLogoBadge(
                    url: team.logoURL,
                    abbreviation: team.abbreviation,
                    colorHex: team.primaryColorHex,
                    size: 34
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text(team.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ClutchTheme.primaryText)
                        .lineLimit(1)

                    Text(team.conference)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundStyle(ClutchTheme.tertiaryText)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(isSelected ? ClutchTheme.favoriteGold : Color.white.opacity(0.22))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isSelected ? ClutchTheme.favoriteGold.opacity(0.08) : ClutchTheme.cardSurface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(
                                isSelected ? ClutchTheme.favoriteHairline : ClutchTheme.hairline,
                                lineWidth: ClutchTheme.hairlineWidth
                            )
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(ClutchPressButtonStyle(pressedScale: 0.985, pressedOpacity: 0.88))
    }

    // MARK: - Bottom Bar

    private var bottomActionBar: some View {
        HStack(spacing: 12) {
            if currentStepIndex > 0 {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        currentStepIndex -= 1
                        searchText = ""
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Back")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(ClutchTheme.secondaryText)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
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
            }

            let totalCount = favoritesStore.favoriteTeamIDs.count
            Text(totalCount == 1 ? "1 favorite team total" : "\(totalCount) favorite teams total")
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(ClutchTheme.tertiaryText)

            Spacer()

            Button {
                advanceOrFinish()
            } label: {
                HStack(spacing: 6) {
                    Text(primaryButtonTitle)
                        .font(.system(size: 14, weight: .bold))
                    if !isLastStep {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                    }
                }
                .foregroundStyle(Color.black)
                .padding(.horizontal, 22)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white)
                )
            }
            .buttonStyle(ClutchPressButtonStyle())
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 16)
    }

    private var primaryButtonTitle: String {
        if isLastStep {
            return isFromSettings ? "Save Favorites" : "Start Watching"
        }
        return "Continue"
    }

    private func advanceOrFinish() {
        if isLastStep {
            favoritesStore.hasCompletedOnboarding = true
            dismiss()
        } else {
            withAnimation(.easeInOut(duration: 0.18)) {
                currentStepIndex += 1
                searchText = ""
            }
        }
    }
}
