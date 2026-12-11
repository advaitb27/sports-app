import SwiftUI

enum ClutchTheme {
    // MARK: - Core OLED Surfaces
    static let background = Color.black
    static let cardSurface = Color(hex: "#0B0B0D")
    static let cardElevatedSurface = Color(hex: "#121216")
    static let pillSurface = Color(hex: "#141418")

    // MARK: - Hairlines & Dividers
    static let hairline = Color.white.opacity(0.10)
    static let subtleHairline = Color.white.opacity(0.06)
    static let favoriteHairline = Color(hex: "#F5B942").opacity(0.45)

    // MARK: - Typography Colors
    static let primaryText = Color.white
    static let secondaryText = Color.white.opacity(0.68)
    static let tertiaryText = Color.white.opacity(0.42)

    // MARK: - Semantic Accents
    static let liveRed = Color(hex: "#FF3B30")
    static let favoriteGold = Color(hex: "#F5B942")
    static let redZoneAmber = Color(hex: "#FF9F0A")
    static let thrillerAccent = Color(hex: "#FF453A")
    static let crunchAccent = Color(hex: "#FF9F0A")
    static let competitiveAccent = Color(hex: "#30D158")
    static let demoPurple = Color(hex: "#BF5AF2")

    // MARK: - Layout Metrics
    static let cardCornerRadius: CGFloat = 14
    static let pillCornerRadius: CGFloat = 8
    static let hairlineWidth: CGFloat = 1
}

// MARK: - Safe Hex Color Extension (Zero Force Unwraps)

extension Color {
    init(hex: String, fallback: Color = .white) {
        let cleaned = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var rgbValue: UInt64 = 0
        guard Scanner(string: cleaned).scanHexInt64(&rgbValue) else {
            self = fallback
            return
        }

        switch cleaned.count {
        case 6:
            let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
            let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
            let b = Double(rgbValue & 0x0000FF) / 255.0
            self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
        case 8:
            let r = Double((rgbValue & 0xFF000000) >> 24) / 255.0
            let g = Double((rgbValue & 0x00FF0000) >> 16) / 255.0
            let b = Double((rgbValue & 0x0000FF00) >> 8) / 255.0
            let a = Double(rgbValue & 0x000000FF) / 255.0
            self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
        default:
            self = fallback
        }
    }
}

// MARK: - Pulsing Live Dot

struct PulsingLiveDot: View {
    var color: Color = ClutchTheme.liveRed
    var size: CGFloat = 7

    @State private var isPulsing = false

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.32))
                .frame(width: size * 2.0, height: size * 2.0)
                .scaleEffect(isPulsing ? 1.18 : 0.72)
                .opacity(isPulsing ? 0.14 : 0.68)

            Circle()
                .fill(color)
                .frame(width: size, height: size)
        }
        .frame(width: size * 2.0, height: size * 2.0)
        .onAppear {
            guard !isPulsing else { return }
            withAnimation(.easeInOut(duration: 1.35).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
        .onDisappear {
            isPulsing = false
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Tactile Button Styles

struct ClutchPressButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.98
    var pressedOpacity: Double = 0.82

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? pressedOpacity : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct ClutchRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                configuration.isPressed
                    ? Color.white.opacity(0.05)
                    : Color.clear
            )
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Shared Team Logo Badge with Monogram Fallback

struct TeamLogoBadge: View {
    let url: URL?
    let abbreviation: String
    let colorHex: String?
    var size: CGFloat = 30

    private var accentColor: Color {
        if let colorHex, !colorHex.isEmpty {
            return Color(hex: colorHex, fallback: Color.white.opacity(0.2))
        }
        return Color.white.opacity(0.2)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(accentColor.opacity(0.18))
                .overlay(
                    Circle()
                        .stroke(accentColor.opacity(0.38), lineWidth: 0.85)
                )

            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .padding(size * 0.13)
                    case .empty, .failure:
                        monogram
                    @unknown default:
                        monogram
                    }
                }
            } else {
                monogram
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var monogram: some View {
        Text(String(abbreviation.prefix(3)).uppercased())
            .font(.system(size: max(8, size * 0.30), weight: .bold))
            .foregroundStyle(ClutchTheme.primaryText)
            .minimumScaleFactor(0.65)
            .lineLimit(1)
    }
}

// MARK: - Formatting Helpers

@MainActor
enum ClutchFormatters {
    static func relativeTimeString(from date: Date, now: Date = Date()) -> String {
        let elapsed = max(0, Int(now.timeIntervalSince(date)))
        if elapsed < 60 {
            return "Just now"
        } else if elapsed < 3600 {
            return "\(elapsed / 60)m ago"
        } else if elapsed < 86_400 {
            return "\(elapsed / 3600)h ago"
        } else {
            return "\(elapsed / 86_400)d ago"
        }
    }

    static func updatedClockString(from date: Date?) -> String {
        guard let date else { return "—" }
        return timeOnlyFormatter.string(from: date)
    }

    static func upcomingStartString(from date: Date?) -> String {
        guard let date else { return "TBD" }
        return upcomingFormatter.string(from: date)
    }

    private static let timeOnlyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm:ss a"
        return formatter
    }()

    private static let upcomingFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter
    }()
}

// MARK: - Identifiable URL Wrapper for Sheets

struct IdentifiableURL: Identifiable, Hashable {
    let id: String
    let url: URL

    init(url: URL) {
        self.id = url.absoluteString
        self.url = url
    }
}
