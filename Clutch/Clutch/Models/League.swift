import Foundation

enum League: String, CaseIterable, Identifiable, Codable, Sendable {
    case nba
    case cfb
    case nfl
    case mlb

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .nba: return "NBA"
        case .cfb: return "CFB"
        case .nfl: return "NFL"
        case .mlb: return "MLB"
        }
    }

    var fullName: String {
        switch self {
        case .nba: return "NBA"
        case .cfb: return "College Football"
        case .nfl: return "NFL"
        case .mlb: return "MLB"
        }
    }

    var accentColorHex: String {
        switch self {
        case .nba: return "#D96B27"
        case .cfb: return "#C99A2E"
        case .nfl: return "#3B7DD8"
        case .mlb: return "#2F9E66"
        }
    }

    var scoreboardURL: URL {
        switch self {
        case .nba:
            return Self.makeESPNURL(path: "/apis/site/v2/sports/basketball/nba/scoreboard")
        case .cfb:
            return Self.makeESPNURL(
                path: "/apis/site/v2/sports/football/college-football/scoreboard",
                queryItems: [
                    URLQueryItem(name: "groups", value: "80"),
                    URLQueryItem(name: "limit", value: "100")
                ]
            )
        case .nfl:
            return Self.makeESPNURL(path: "/apis/site/v2/sports/football/nfl/scoreboard")
        case .mlb:
            return Self.makeESPNURL(path: "/apis/site/v2/sports/baseball/mlb/scoreboard")
        }
    }

    var newsURL: URL {
        switch self {
        case .nba:
            return Self.makeESPNURL(path: "/apis/site/v2/sports/basketball/nba/news")
        case .cfb:
            return Self.makeESPNURL(path: "/apis/site/v2/sports/football/college-football/news")
        case .nfl:
            return Self.makeESPNURL(path: "/apis/site/v2/sports/football/nfl/news")
        case .mlb:
            return Self.makeESPNURL(path: "/apis/site/v2/sports/baseball/mlb/news")
        }
    }

    private static func makeESPNURL(path: String, queryItems: [URLQueryItem]? = nil) -> URL {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "site.api.espn.com"
        components.path = path
        components.queryItems = queryItems
        return components.url ?? URL(fileURLWithPath: "/")
    }
}
