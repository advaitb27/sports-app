import SwiftUI

// MARK: - MLB Diamond & Situation Strip

struct MLBDiamondView: View {
    let situation: GameSituation
    let inning: Int

    private var outsCount: Int {
        min(max(situation.outs ?? 0, 0), 3)
    }

    var body: some View {
        HStack(spacing: 14) {
            // Basepath Diamond Graphic (1st, 2nd, 3rd)
            DiamondBasesGraphic(
                onFirst: situation.onFirst,
                onSecond: situation.onSecond,
                onThird: situation.onThird
            )

            // Inning Half Indicator + Inning Number
            HStack(spacing: 4) {
                if let half = situation.inningHalf {
                    inningArrow(for: half)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(ClutchTheme.secondaryText)
                }
                Text(ordinalInning(inning))
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(ClutchTheme.primaryText)
            }

            // Outs Dots
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(index < outsCount ? ClutchTheme.favoriteGold : Color.white.opacity(0.16))
                        .frame(width: 6, height: 6)
                }
                Text(outsCount == 1 ? "1 OUT" : "\(outsCount) OUTS")
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(ClutchTheme.tertiaryText)
            }

            // Optional Balls-Strikes Count
            if let balls = situation.balls, let strikes = situation.strikes {
                Text("\(balls)-\(strikes)")
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(ClutchTheme.secondaryText)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.white.opacity(0.07))
                    )
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(ClutchTheme.subtleHairline, lineWidth: ClutchTheme.hairlineWidth)
                )
        )
    }

    @ViewBuilder
    private func inningArrow(for half: InningHalf) -> some View {
        switch half {
        case .top:
            Image(systemName: "arrowtriangle.up.fill")
        case .bottom:
            Image(systemName: "arrowtriangle.down.fill")
        case .middle:
            Text("MID")
        case .end:
            Text("END")
        }
    }

    private func ordinalInning(_ value: Int) -> String {
        guard value > 0 else { return "—" }
        switch value % 100 {
        case 11, 12, 13:
            return "\(value)th"
        default:
            switch value % 10 {
            case 1: return "\(value)st"
            case 2: return "\(value)nd"
            case 3: return "\(value)rd"
            default: return "\(value)th"
            }
        }
    }
}

private struct DiamondBasesGraphic: View {
    let onFirst: Bool
    let onSecond: Bool
    let onThird: Bool

    private let baseSize: CGFloat = 8

    var body: some View {
        ZStack {
            // Second base (top)
            baseDiamond(occupied: onSecond)
                .offset(x: 0, y: -6.5)

            // Third base (left)
            baseDiamond(occupied: onThird)
                .offset(x: -7.5, y: 1.5)

            // First base (right)
            baseDiamond(occupied: onFirst)
                .offset(x: 7.5, y: 1.5)
        }
        .frame(width: 26, height: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityBasesText)
    }

    private func baseDiamond(occupied: Bool) -> some View {
        Rectangle()
            .fill(occupied ? ClutchTheme.favoriteGold : Color.clear)
            .overlay(
                Rectangle()
                    .stroke(
                        occupied ? ClutchTheme.favoriteGold : Color.white.opacity(0.32),
                        lineWidth: 1.2
                    )
            )
            .frame(width: baseSize, height: baseSize)
            .rotationEffect(.degrees(45))
    }

    private var accessibilityBasesText: String {
        var bases: [String] = []
        if onFirst { bases.append("first") }
        if onSecond { bases.append("second") }
        if onThird { bases.append("third") }
        if bases.isEmpty { return "Bases empty" }
        if bases.count == 3 { return "Bases loaded" }
        return "Runners on " + bases.joined(separator: " and ")
    }
}

// MARK: - NFL / CFB Down & Distance + Red Zone Strip

struct FootballSituationView: View {
    let situation: GameSituation

    private var formattedDownDistance: String? {
        if let text = situation.downDistanceText?.trimmingCharacters(in: .whitespacesAndNewlines),
           !text.isEmpty {
            return text
        }
        if let down = situation.down, let distance = situation.distance {
            return "\(ordinalDown(down)) & \(distance)"
        }
        return nil
    }

    var body: some View {
        if formattedDownDistance != nil || situation.isRedZone {
            HStack(spacing: 8) {
                if situation.isRedZone {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(ClutchTheme.redZoneAmber)
                            .frame(width: 6, height: 6)
                        Text("RED ZONE")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.6)
                            .foregroundStyle(ClutchTheme.redZoneAmber)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(ClutchTheme.redZoneAmber.opacity(0.14))
                    )
                }

                if let text = formattedDownDistance {
                    Text(text)
                        .font(.system(size: 12, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(ClutchTheme.primaryText)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        situation.isRedZone
                            ? ClutchTheme.redZoneAmber.opacity(0.06)
                            : Color.white.opacity(0.03)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(
                                situation.isRedZone
                                    ? ClutchTheme.redZoneAmber.opacity(0.28)
                                    : ClutchTheme.subtleHairline,
                                lineWidth: ClutchTheme.hairlineWidth
                            )
                    )
            )
        }
    }

    private func ordinalDown(_ down: Int) -> String {
        switch down {
        case 1: return "1st"
        case 2: return "2nd"
        case 3: return "3rd"
        case 4: return "4th"
        default: return "\(down)th"
        }
    }
}

// MARK: - Live Last Play Strip (NBA & Clutch Plays)

struct LastPlayStripView: View {
    let text: String
    var accent: Color = ClutchTheme.tertiaryText

    private var cleanedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        if !cleanedText.isEmpty {
            HStack(spacing: 7) {
                Circle()
                    .fill(accent.opacity(0.75))
                    .frame(width: 4, height: 4)

                Text(cleanedText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(ClutchTheme.secondaryText)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.white.opacity(0.03))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(ClutchTheme.subtleHairline, lineWidth: ClutchTheme.hairlineWidth)
                    )
            )
        }
    }
}
