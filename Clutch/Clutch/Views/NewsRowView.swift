import SwiftUI

struct NewsRowView: View {
    let article: NewsArticle
    let isFavoriteRelated: Bool
    let onTap: () -> Void

    private var leagueAccent: Color {
        Color(hex: article.league.accentColorHex, fallback: .white)
    }

    private var isBreakingFresh: Bool {
        Date().timeIntervalSince(article.publishedAt) < 1800
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 10) {
                if isFavoriteRelated {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(ClutchTheme.favoriteGold)
                        .frame(width: 2.5)
                        .padding(.vertical, 2)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(article.league.displayName)
                            .font(.system(size: 9, weight: .bold))
                            .tracking(0.7)
                            .foregroundStyle(leagueAccent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(leagueAccent.opacity(0.14))
                            )

                        if isFavoriteRelated {
                            HStack(spacing: 3) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 8))
                                Text("YOUR TEAM")
                                    .font(.system(size: 9, weight: .bold))
                                    .tracking(0.5)
                            }
                            .foregroundStyle(ClutchTheme.favoriteGold)
                        }

                        Spacer(minLength: 4)

                        HStack(spacing: 4) {
                            if isBreakingFresh {
                                Circle()
                                    .fill(ClutchTheme.liveRed)
                                    .frame(width: 5, height: 5)
                            }

                            Text(ClutchFormatters.relativeTimeString(from: article.publishedAt))
                                .font(.system(size: 11, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(
                                    isBreakingFresh ? ClutchTheme.secondaryText : ClutchTheme.tertiaryText
                                )
                        }
                    }

                    Text(article.headline)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(ClutchTheme.primaryText)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)

                    if let description = article.description?.trimmingCharacters(in: .whitespacesAndNewlines),
                       !description.isEmpty {
                        Text(description)
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(ClutchTheme.secondaryText)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(ClutchRowButtonStyle())
        .disabled(article.articleURL == nil)
    }
}
