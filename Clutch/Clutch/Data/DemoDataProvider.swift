import Foundation

enum DemoDataProvider {
    static func mockGames(referenceDate: Date = Date()) -> [Game] {
        [
            // 1. NBA 2OT Thriller — National TV (TNT)
            Game(
                id: "demo-nba-lal-bos",
                league: .nba,
                state: .live,
                statusDetail: "0:42 - 2OT",
                shortStatusDetail: "0:42 2OT",
                startDate: referenceDate.addingTimeInterval(-9600),
                period: 6,
                displayClock: "0:42",
                clockSeconds: 42,
                awayTeam: GameCompetitor(
                    id: "nba-lal",
                    abbreviation: "LAL",
                    displayName: "Los Angeles Lakers",
                    shortDisplayName: "Lakers",
                    score: 128,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nba/500/lal.png"),
                    colorHex: "#552583",
                    record: "41-25"
                ),
                homeTeam: GameCompetitor(
                    id: "nba-bos",
                    abbreviation: "BOS",
                    displayName: "Boston Celtics",
                    shortDisplayName: "Celtics",
                    score: 127,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nba/500/bos.png"),
                    colorHex: "#007A33",
                    record: "49-17"
                ),
                broadcasts: [
                    BroadcastInfo(network: "TNT", market: "national", type: "TV")
                ],
                situation: GameSituation(
                    lastPlayText: "LeBron James makes 26-foot step-back three-pointer (128-127)"
                ),
                isPostseason: false,
                isOvertime: true,
                venueName: "TD Garden"
            ),

            // 2. CFB Top-10 Upset Alert / Red-Zone 4th Quarter — National TV (ESPN)
            Game(
                id: "demo-cfb-miss-uga",
                league: .cfb,
                state: .live,
                statusDetail: "1:54 - 4th",
                shortStatusDetail: "1:54 Q4",
                startDate: referenceDate.addingTimeInterval(-10800),
                period: 4,
                displayClock: "1:54",
                clockSeconds: 114,
                awayTeam: GameCompetitor(
                    id: "cfb-miss",
                    abbreviation: "MISS",
                    displayName: "Ole Miss Rebels",
                    shortDisplayName: "Ole Miss",
                    score: 24,
                    rank: 14,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/ncaa/500/145.png"),
                    colorHex: "#CE1126",
                    record: "8-2"
                ),
                homeTeam: GameCompetitor(
                    id: "cfb-uga",
                    abbreviation: "UGA",
                    displayName: "Georgia Bulldogs",
                    shortDisplayName: "Georgia",
                    score: 27,
                    rank: 3,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/ncaa/500/61.png"),
                    colorHex: "#BA0C2F",
                    record: "9-1"
                ),
                broadcasts: [
                    BroadcastInfo(network: "ESPN", market: "national", type: "TV")
                ],
                situation: GameSituation(
                    down: 2,
                    distance: 6,
                    downDistanceText: "2nd & Goal at UGA 6",
                    yardLine: 6,
                    isRedZone: true,
                    possessionTeamId: "cfb-miss",
                    lastPlayText: "Pass complete to Tre Harris for 18 yds to the UGA 6"
                ),
                isPostseason: false,
                isOvertime: false,
                venueName: "Sanford Stadium"
            ),

            // 3. MLB 9th Inning Bases Loaded, 2 Outs — National TV (FOX)
            Game(
                id: "demo-mlb-lad-nyy",
                league: .mlb,
                state: .live,
                statusDetail: "Bot 9th",
                shortStatusDetail: "Bot 9",
                startDate: referenceDate.addingTimeInterval(-10200),
                period: 9,
                displayClock: "",
                clockSeconds: nil,
                awayTeam: GameCompetitor(
                    id: "mlb-lad",
                    abbreviation: "LAD",
                    displayName: "Los Angeles Dodgers",
                    shortDisplayName: "Dodgers",
                    score: 4,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/mlb/500/lad.png"),
                    colorHex: "#005A9C",
                    record: "88-54"
                ),
                homeTeam: GameCompetitor(
                    id: "mlb-nyy",
                    abbreviation: "NYY",
                    displayName: "New York Yankees",
                    shortDisplayName: "Yankees",
                    score: 3,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/mlb/500/nyy.png"),
                    colorHex: "#132448",
                    record: "84-58"
                ),
                broadcasts: [
                    BroadcastInfo(network: "FOX", market: "national", type: "TV")
                ],
                situation: GameSituation(
                    balls: 3,
                    strikes: 2,
                    outs: 2,
                    onFirst: true,
                    onSecond: true,
                    onThird: true,
                    inningHalf: .bottom,
                    lastPlayText: "Full count to Aaron Judge with the bases loaded and two outs"
                ),
                isPostseason: false,
                isOvertime: false,
                venueName: "Yankee Stadium"
            ),

            // 4. NFL Close 4th Quarter Game — National TV (CBS / Paramount+)
            Game(
                id: "demo-nfl-kc-buf",
                league: .nfl,
                state: .live,
                statusDetail: "3:12 - 4th",
                shortStatusDetail: "3:12 Q4",
                startDate: referenceDate.addingTimeInterval(-9900),
                period: 4,
                displayClock: "3:12",
                clockSeconds: 192,
                awayTeam: GameCompetitor(
                    id: "nfl-kc",
                    abbreviation: "KC",
                    displayName: "Kansas City Chiefs",
                    shortDisplayName: "Chiefs",
                    score: 27,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nfl/500/kc.png"),
                    colorHex: "#E31837",
                    record: "11-2"
                ),
                homeTeam: GameCompetitor(
                    id: "nfl-buf",
                    abbreviation: "BUF",
                    displayName: "Buffalo Bills",
                    shortDisplayName: "Bills",
                    score: 24,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nfl/500/buf.png"),
                    colorHex: "#00338D",
                    record: "10-3"
                ),
                broadcasts: [
                    BroadcastInfo(network: "CBS", market: "national", type: "TV"),
                    BroadcastInfo(network: "Paramount+", market: "national", type: "Streaming")
                ],
                situation: GameSituation(
                    down: 3,
                    distance: 4,
                    downDistanceText: "3rd & 4 at KC 38",
                    yardLine: 38,
                    isRedZone: false,
                    possessionTeamId: "nfl-buf",
                    lastPlayText: "Josh Allen scrambles right for 6 yds to the KC 38"
                ),
                isPostseason: false,
                isOvertime: false,
                venueName: "Highmark Stadium"
            ),

            // 5. NBA Blowout on RSN + Out-of-Market (FanDuel Sports Network + NBA League Pass -> NO Watch button)
            Game(
                id: "demo-nba-cha-det",
                league: .nba,
                state: .live,
                statusDetail: "4:18 - 3rd",
                shortStatusDetail: "4:18 Q3",
                startDate: referenceDate.addingTimeInterval(-5400),
                period: 3,
                displayClock: "4:18",
                clockSeconds: 258,
                awayTeam: GameCompetitor(
                    id: "nba-cha",
                    abbreviation: "CHA",
                    displayName: "Charlotte Hornets",
                    shortDisplayName: "Hornets",
                    score: 74,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nba/500/cha.png"),
                    colorHex: "#00788C",
                    record: "19-47"
                ),
                homeTeam: GameCompetitor(
                    id: "nba-det",
                    abbreviation: "DET",
                    displayName: "Detroit Pistons",
                    shortDisplayName: "Pistons",
                    score: 106,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nba/500/det.png"),
                    colorHex: "#C8102E",
                    record: "36-30"
                ),
                broadcasts: [
                    BroadcastInfo(network: "FanDuel Sports Network Detroit", market: "home", type: "TV"),
                    BroadcastInfo(network: "NBA League Pass", market: "national", type: "Streaming")
                ],
                situation: GameSituation(
                    lastPlayText: "Cade Cunningham driving layup extends lead to 32"
                ),
                isPostseason: false,
                isOvertime: false,
                venueName: "Little Caesars Arena"
            ),

            // 6. MLB Early-Inning Game on RSN + MLB.tv (NESN + MLB.tv -> NO Watch button)
            Game(
                id: "demo-mlb-tb-bos",
                league: .mlb,
                state: .live,
                statusDetail: "Top 2nd",
                shortStatusDetail: "Top 2",
                startDate: referenceDate.addingTimeInterval(-1800),
                period: 2,
                displayClock: "",
                clockSeconds: nil,
                awayTeam: GameCompetitor(
                    id: "mlb-tb",
                    abbreviation: "TB",
                    displayName: "Tampa Bay Rays",
                    shortDisplayName: "Rays",
                    score: 1,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/mlb/500/tb.png"),
                    colorHex: "#092C5C",
                    record: "72-70"
                ),
                homeTeam: GameCompetitor(
                    id: "mlb-bos",
                    abbreviation: "BOS",
                    displayName: "Boston Red Sox",
                    shortDisplayName: "Red Sox",
                    score: 0,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/mlb/500/bos.png"),
                    colorHex: "#BD3039",
                    record: "76-66"
                ),
                broadcasts: [
                    BroadcastInfo(network: "NESN", market: "home", type: "TV"),
                    BroadcastInfo(network: "MLB.tv", market: "national", type: "Streaming")
                ],
                situation: GameSituation(
                    balls: 1,
                    strikes: 1,
                    outs: 1,
                    onFirst: false,
                    onSecond: false,
                    onThird: false,
                    inningHalf: .top,
                    lastPlayText: "Yandy Diaz grounds out to shortstop"
                ),
                isPostseason: false,
                isOvertime: false,
                venueName: "Fenway Park"
            ),

            // 7. Upcoming NBA Game (for upcoming fallback & schedule preview)
            Game(
                id: "demo-pre-nba-gsw-den",
                league: .nba,
                state: .pre,
                statusDetail: "Tonight 10:00 PM ET",
                shortStatusDetail: "10:00 PM ET",
                startDate: referenceDate.addingTimeInterval(3600),
                period: 0,
                displayClock: "",
                clockSeconds: nil,
                awayTeam: GameCompetitor(
                    id: "nba-gsw",
                    abbreviation: "GSW",
                    displayName: "Golden State Warriors",
                    shortDisplayName: "Warriors",
                    score: 0,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nba/500/gs.png"),
                    colorHex: "#1D428A",
                    record: "39-27"
                ),
                homeTeam: GameCompetitor(
                    id: "nba-den",
                    abbreviation: "DEN",
                    displayName: "Denver Nuggets",
                    shortDisplayName: "Nuggets",
                    score: 0,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nba/500/den.png"),
                    colorHex: "#0E2240",
                    record: "44-22"
                ),
                broadcasts: [
                    BroadcastInfo(network: "ABC", market: "national", type: "TV")
                ],
                situation: nil,
                isPostseason: false,
                isOvertime: false,
                venueName: "Ball Arena"
            ),

            // 8. Upcoming NFL Game
            Game(
                id: "demo-pre-nfl-sf-phi",
                league: .nfl,
                state: .pre,
                statusDetail: "Tonight 8:20 PM ET",
                shortStatusDetail: "8:20 PM ET",
                startDate: referenceDate.addingTimeInterval(5400),
                period: 0,
                displayClock: "",
                clockSeconds: nil,
                awayTeam: GameCompetitor(
                    id: "nfl-sf",
                    abbreviation: "SF",
                    displayName: "San Francisco 49ers",
                    shortDisplayName: "49ers",
                    score: 0,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nfl/500/sf.png"),
                    colorHex: "#AA0000",
                    record: "9-4"
                ),
                homeTeam: GameCompetitor(
                    id: "nfl-phi",
                    abbreviation: "PHI",
                    displayName: "Philadelphia Eagles",
                    shortDisplayName: "Eagles",
                    score: 0,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/nfl/500/phi.png"),
                    colorHex: "#004C54",
                    record: "11-2"
                ),
                broadcasts: [
                    BroadcastInfo(network: "NBC", market: "national", type: "TV"),
                    BroadcastInfo(network: "Peacock", market: "national", type: "Streaming")
                ],
                situation: nil,
                isPostseason: false,
                isOvertime: false,
                venueName: "Lincoln Financial Field"
            ),

            // 9. Upcoming CFB Top-10 Matchup
            Game(
                id: "demo-pre-cfb-tex-osu",
                league: .cfb,
                state: .pre,
                statusDetail: "Tomorrow 3:30 PM ET",
                shortStatusDetail: "3:30 PM ET",
                startDate: referenceDate.addingTimeInterval(9000),
                period: 0,
                displayClock: "",
                clockSeconds: nil,
                awayTeam: GameCompetitor(
                    id: "cfb-tex",
                    abbreviation: "TEX",
                    displayName: "Texas Longhorns",
                    shortDisplayName: "Texas",
                    score: 0,
                    rank: 7,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/ncaa/500/251.png"),
                    colorHex: "#BF5700",
                    record: "9-1"
                ),
                homeTeam: GameCompetitor(
                    id: "cfb-osu",
                    abbreviation: "OSU",
                    displayName: "Ohio State Buckeyes",
                    shortDisplayName: "Ohio State",
                    score: 0,
                    rank: 5,
                    logoURL: URL(string: "https://a.espncdn.com/i/teamlogos/ncaa/500/194.png"),
                    colorHex: "#BB0000",
                    record: "9-1"
                ),
                broadcasts: [
                    BroadcastInfo(network: "FOX", market: "national", type: "TV")
                ],
                situation: nil,
                isPostseason: false,
                isOvertime: false,
                venueName: "Ohio Stadium"
            )
        ]
    }

    static func mockNews(referenceDate: Date = Date()) -> [NewsArticle] {
        [
            NewsArticle(
                id: "demo-news-1",
                league: .nba,
                headline: "Lakers and Celtics trade clutch buckets in double-overtime classic at TD Garden",
                description: "LeBron James and Jayson Tatum have combined for 78 points in a marathon rivalry showdown on TNT.",
                publishedAt: referenceDate.addingTimeInterval(-120),
                articleURL: URL(string: "https://www.espn.com/nba/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["LAL", "BOS"],
                relatedTeamNames: ["Los Angeles Lakers", "Lakers", "Boston Celtics", "Celtics"]
            ),
            NewsArticle(
                id: "demo-news-2",
                league: .cfb,
                headline: "No. 14 Ole Miss marches inside the Georgia 10-yard line with under two minutes left",
                description: "The Rebels are threatening a massive SEC upset in Athens with CFP seeding on the line.",
                publishedAt: referenceDate.addingTimeInterval(-360),
                articleURL: URL(string: "https://www.espn.com/college-football/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["MISS", "UGA"],
                relatedTeamNames: ["Ole Miss Rebels", "Ole Miss", "Georgia Bulldogs", "Georgia"]
            ),
            NewsArticle(
                id: "demo-news-3",
                league: .mlb,
                headline: "Yankees load the bases in the bottom of the 9th against Dodgers closer",
                description: "Aaron Judge steps up to the plate representing the winning run in a 4-3 thriller in the Bronx.",
                publishedAt: referenceDate.addingTimeInterval(-660),
                articleURL: URL(string: "https://www.espn.com/mlb/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["NYY", "LAD"],
                relatedTeamNames: ["New York Yankees", "Yankees", "Los Angeles Dodgers", "Dodgers"]
            ),
            NewsArticle(
                id: "demo-news-4",
                league: .nfl,
                headline: "Josh Allen leads Buffalo into Kansas City territory trailing by three late in Q4",
                description: "Bills convert back-to-back third downs as the AFC top-seed battle comes down to the final drive.",
                publishedAt: referenceDate.addingTimeInterval(-1080),
                articleURL: URL(string: "https://www.espn.com/nfl/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["BUF", "KC"],
                relatedTeamNames: ["Buffalo Bills", "Bills", "Kansas City Chiefs", "Chiefs"]
            ),
            NewsArticle(
                id: "demo-news-5",
                league: .nba,
                headline: "Stephen Curry cleared to play tonight as Warriors visit Nikola Jokic and Nuggets",
                description: "Golden State's All-Star guard was upgraded from questionable ahead of tipoff on ABC.",
                publishedAt: referenceDate.addingTimeInterval(-1500),
                articleURL: URL(string: "https://www.espn.com/nba/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["GSW", "DEN"],
                relatedTeamNames: ["Golden State Warriors", "Warriors", "Denver Nuggets", "Nuggets"]
            ),
            NewsArticle(
                id: "demo-news-6",
                league: .nfl,
                headline: "49ers activate key defensive starter ahead of primetime clash with Eagles",
                description: "San Francisco gets a major front-seven boost before Sunday night's NFC rematch in Philadelphia.",
                publishedAt: referenceDate.addingTimeInterval(-2040),
                articleURL: URL(string: "https://www.espn.com/nfl/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["SF", "PHI"],
                relatedTeamNames: ["San Francisco 49ers", "49ers", "Philadelphia Eagles", "Eagles"]
            ),
            NewsArticle(
                id: "demo-news-7",
                league: .cfb,
                headline: "CFP Selection Committee Chair weighs strength of schedule ahead of Texas-Ohio State",
                description: "Top-10 non-conference wins remain a primary tiebreaker heading into championship month.",
                publishedAt: referenceDate.addingTimeInterval(-2820),
                articleURL: URL(string: "https://www.espn.com/college-football/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["TEX", "OSU"],
                relatedTeamNames: ["Texas Longhorns", "Texas", "Ohio State Buckeyes", "Ohio State"]
            ),
            NewsArticle(
                id: "demo-news-8",
                league: .mlb,
                headline: "Shohei Ohtani's two-run double sparks early Dodgers rally at Yankee Stadium",
                description: "Los Angeles jumped out to a 4-1 lead before New York's bullpen quieted the bats in the middle innings.",
                publishedAt: referenceDate.addingTimeInterval(-3480),
                articleURL: URL(string: "https://www.espn.com/mlb/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["LAD", "NYY"],
                relatedTeamNames: ["Los Angeles Dodgers", "Dodgers", "New York Yankees", "Yankees"]
            ),
            NewsArticle(
                id: "demo-news-9",
                league: .nba,
                headline: "Cade Cunningham posts 28 points through three quarters as Pistons cruise past Hornets",
                description: "Detroit's offense has shot 57% from the field to build a 32-point advantage.",
                publishedAt: referenceDate.addingTimeInterval(-4500),
                articleURL: URL(string: "https://www.espn.com/nba/"),
                imageURL: nil,
                relatedTeamAbbreviations: ["DET", "CHA"],
                relatedTeamNames: ["Detroit Pistons", "Pistons", "Charlotte Hornets", "Hornets"]
            )
        ]
    }

    static func mockHighlights(referenceDate: Date = Date()) -> [HighlightClip] {
        guard let hlsPrimary = URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8"),
              let hlsSecondary = URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_16x9/bipbop_16x9_variant.m3u8") else {
            return []
        }

        return [
            HighlightClip(
                id: "demo-hl-nba-1",
                league: .nba,
                headline: "LeBron drains step-back three in 2OT to put Lakers ahead at TD Garden",
                description: "Clutch 26-footer with 42 seconds remaining gives Los Angeles a 128-127 edge over Boston.",
                thumbnailURL: URL(string: "https://a.espncdn.com/i/teamlogos/nba/500/lal.png"),
                videoURL: hlsPrimary,
                durationSeconds: 42,
                publishedAt: referenceDate.addingTimeInterval(-90),
                teamAbbreviations: ["LAL", "BOS"],
                matchupLabel: "LAL vs BOS",
                isFromLiveGame: true
            ),
            HighlightClip(
                id: "demo-hl-cfb-1",
                league: .cfb,
                headline: "Tre Harris hauls in 18-yard strike to put Ole Miss inside the Georgia 6",
                description: "No. 14 Rebels threaten a fourth-quarter upset between the hedges.",
                thumbnailURL: URL(string: "https://a.espncdn.com/i/teamlogos/ncaa/500/145.png"),
                videoURL: hlsSecondary,
                durationSeconds: 35,
                publishedAt: referenceDate.addingTimeInterval(-240),
                teamAbbreviations: ["MISS", "UGA"],
                matchupLabel: "MISS vs UGA",
                isFromLiveGame: true
            ),
            HighlightClip(
                id: "demo-hl-mlb-1",
                league: .mlb,
                headline: "Yankees load the bases in the bottom of the 9th with two outs vs. Dodgers",
                description: "Full-count drama in the Bronx with Aaron Judge representing the winning run.",
                thumbnailURL: URL(string: "https://a.espncdn.com/i/teamlogos/mlb/500/nyy.png"),
                videoURL: hlsPrimary,
                durationSeconds: 51,
                publishedAt: referenceDate.addingTimeInterval(-420),
                teamAbbreviations: ["LAD", "NYY"],
                matchupLabel: "LAD vs NYY",
                isFromLiveGame: true
            ),
            HighlightClip(
                id: "demo-hl-nfl-1",
                league: .nfl,
                headline: "Josh Allen escapes the pocket on 3rd down to extend Buffalo's final drive",
                description: "Bills cross midfield trailing Kansas City by three late in the 4th quarter.",
                thumbnailURL: URL(string: "https://a.espncdn.com/i/teamlogos/nfl/500/buf.png"),
                videoURL: hlsSecondary,
                durationSeconds: 38,
                publishedAt: referenceDate.addingTimeInterval(-600),
                teamAbbreviations: ["KC", "BUF"],
                matchupLabel: "KC vs BUF",
                isFromLiveGame: true
            ),
            HighlightClip(
                id: "demo-hl-nba-2",
                league: .nba,
                headline: "Cade Cunningham slices through the lane for an and-one finish",
                description: "Detroit extends its third-quarter cushion behind Cunningham's 28-point night.",
                thumbnailURL: URL(string: "https://a.espncdn.com/i/teamlogos/nba/500/det.png"),
                videoURL: hlsPrimary,
                durationSeconds: 29,
                publishedAt: referenceDate.addingTimeInterval(-1500),
                teamAbbreviations: ["CHA", "DET"],
                matchupLabel: "CHA vs DET",
                isFromLiveGame: true
            ),
            HighlightClip(
                id: "demo-hl-mlb-2",
                league: .mlb,
                headline: "Shohei Ohtani rips a two-run double into the right-center gap",
                description: "Dodgers strike early in the Bronx behind Ohtani's 112 mph laser.",
                thumbnailURL: URL(string: "https://a.espncdn.com/i/teamlogos/mlb/500/lad.png"),
                videoURL: hlsSecondary,
                durationSeconds: 47,
                publishedAt: referenceDate.addingTimeInterval(-2700),
                teamAbbreviations: ["LAD", "NYY"],
                matchupLabel: "LAD vs NYY",
                isFromLiveGame: false
            )
        ]
    }
}
