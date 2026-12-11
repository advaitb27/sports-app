import Foundation

enum TeamDirectory {
    static let allTeams: [Team] = nbaTeams + cfbTeams + nflTeams + mlbTeams

    private static let teamsByID: [String: Team] = {
        Dictionary(uniqueKeysWithValues: allTeams.map { ($0.id, $0) })
    }()

    static func team(id: String) -> Team? {
        teamsByID[id]
    }

    static func teams(for league: League) -> [Team] {
        switch league {
        case .nba: return nbaTeams
        case .cfb: return cfbTeams
        case .nfl: return nflTeams
        case .mlb: return mlbTeams
        }
    }

    static func teams(for league: League, query: String) -> [Team] {
        let base = teams(for: league)
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return base }

        let lowered = trimmed.lowercased()
        return base.filter { team in
            team.name.lowercased().contains(lowered)
                || team.shortName.lowercased().contains(lowered)
                || team.abbreviation.lowercased().contains(lowered)
                || team.conference.lowercased().contains(lowered)
        }
    }

    // MARK: - NBA (30 Teams)

    static let nbaTeams: [Team] = [
        Team(league: .nba, name: "Atlanta Hawks", shortName: "Hawks", abbreviation: "ATL", conference: "Eastern", primaryColorHex: "#E03A3E"),
        Team(league: .nba, name: "Boston Celtics", shortName: "Celtics", abbreviation: "BOS", conference: "Eastern", primaryColorHex: "#007A33"),
        Team(league: .nba, name: "Brooklyn Nets", shortName: "Nets", abbreviation: "BKN", conference: "Eastern", primaryColorHex: "#707271"),
        Team(league: .nba, name: "Charlotte Hornets", shortName: "Hornets", abbreviation: "CHA", conference: "Eastern", primaryColorHex: "#00788C"),
        Team(league: .nba, name: "Chicago Bulls", shortName: "Bulls", abbreviation: "CHI", conference: "Eastern", primaryColorHex: "#CE1141"),
        Team(league: .nba, name: "Cleveland Cavaliers", shortName: "Cavaliers", abbreviation: "CLE", conference: "Eastern", primaryColorHex: "#860038"),
        Team(league: .nba, name: "Dallas Mavericks", shortName: "Mavericks", abbreviation: "DAL", conference: "Western", primaryColorHex: "#00538C"),
        Team(league: .nba, name: "Denver Nuggets", shortName: "Nuggets", abbreviation: "DEN", conference: "Western", primaryColorHex: "#0E2240"),
        Team(league: .nba, name: "Detroit Pistons", shortName: "Pistons", abbreviation: "DET", conference: "Eastern", primaryColorHex: "#C8102E"),
        Team(league: .nba, name: "Golden State Warriors", shortName: "Warriors", abbreviation: "GSW", conference: "Western", primaryColorHex: "#1D428A"),
        Team(league: .nba, name: "Houston Rockets", shortName: "Rockets", abbreviation: "HOU", conference: "Western", primaryColorHex: "#CE1141"),
        Team(league: .nba, name: "Indiana Pacers", shortName: "Pacers", abbreviation: "IND", conference: "Eastern", primaryColorHex: "#002D62"),
        Team(league: .nba, name: "LA Clippers", shortName: "Clippers", abbreviation: "LAC", conference: "Western", primaryColorHex: "#C8102E"),
        Team(league: .nba, name: "Los Angeles Lakers", shortName: "Lakers", abbreviation: "LAL", conference: "Western", primaryColorHex: "#552583"),
        Team(league: .nba, name: "Memphis Grizzlies", shortName: "Grizzlies", abbreviation: "MEM", conference: "Western", primaryColorHex: "#5D76A9"),
        Team(league: .nba, name: "Miami Heat", shortName: "Heat", abbreviation: "MIA", conference: "Eastern", primaryColorHex: "#98002E"),
        Team(league: .nba, name: "Milwaukee Bucks", shortName: "Bucks", abbreviation: "MIL", conference: "Eastern", primaryColorHex: "#00471B"),
        Team(league: .nba, name: "Minnesota Timberwolves", shortName: "Timberwolves", abbreviation: "MIN", conference: "Western", primaryColorHex: "#0C2340"),
        Team(league: .nba, name: "New Orleans Pelicans", shortName: "Pelicans", abbreviation: "NOP", conference: "Western", primaryColorHex: "#0C2340"),
        Team(league: .nba, name: "New York Knicks", shortName: "Knicks", abbreviation: "NYK", conference: "Eastern", primaryColorHex: "#F58426"),
        Team(league: .nba, name: "Oklahoma City Thunder", shortName: "Thunder", abbreviation: "OKC", conference: "Western", primaryColorHex: "#007AC1"),
        Team(league: .nba, name: "Orlando Magic", shortName: "Magic", abbreviation: "ORL", conference: "Eastern", primaryColorHex: "#0077C0"),
        Team(league: .nba, name: "Philadelphia 76ers", shortName: "76ers", abbreviation: "PHI", conference: "Eastern", primaryColorHex: "#006BB6"),
        Team(league: .nba, name: "Phoenix Suns", shortName: "Suns", abbreviation: "PHX", conference: "Western", primaryColorHex: "#E56020"),
        Team(league: .nba, name: "Portland Trail Blazers", shortName: "Trail Blazers", abbreviation: "POR", conference: "Western", primaryColorHex: "#E03A3E"),
        Team(league: .nba, name: "Sacramento Kings", shortName: "Kings", abbreviation: "SAC", conference: "Western", primaryColorHex: "#5A2D81"),
        Team(league: .nba, name: "San Antonio Spurs", shortName: "Spurs", abbreviation: "SAS", conference: "Western", primaryColorHex: "#C4CED4"),
        Team(league: .nba, name: "Toronto Raptors", shortName: "Raptors", abbreviation: "TOR", conference: "Eastern", primaryColorHex: "#CE1141"),
        Team(league: .nba, name: "Utah Jazz", shortName: "Jazz", abbreviation: "UTA", conference: "Western", primaryColorHex: "#002B5C"),
        Team(league: .nba, name: "Washington Wizards", shortName: "Wizards", abbreviation: "WAS", conference: "Eastern", primaryColorHex: "#002B5C")
    ]

    // MARK: - NFL (32 Teams)

    static let nflTeams: [Team] = [
        Team(league: .nfl, name: "Arizona Cardinals", shortName: "Cardinals", abbreviation: "ARI", conference: "NFC West", primaryColorHex: "#97233F"),
        Team(league: .nfl, name: "Atlanta Falcons", shortName: "Falcons", abbreviation: "ATL", conference: "NFC South", primaryColorHex: "#A71930"),
        Team(league: .nfl, name: "Baltimore Ravens", shortName: "Ravens", abbreviation: "BAL", conference: "AFC North", primaryColorHex: "#241773"),
        Team(league: .nfl, name: "Buffalo Bills", shortName: "Bills", abbreviation: "BUF", conference: "AFC East", primaryColorHex: "#00338D"),
        Team(league: .nfl, name: "Carolina Panthers", shortName: "Panthers", abbreviation: "CAR", conference: "NFC South", primaryColorHex: "#0085CA"),
        Team(league: .nfl, name: "Chicago Bears", shortName: "Bears", abbreviation: "CHI", conference: "NFC North", primaryColorHex: "#C83803"),
        Team(league: .nfl, name: "Cincinnati Bengals", shortName: "Bengals", abbreviation: "CIN", conference: "AFC North", primaryColorHex: "#FB4F14"),
        Team(league: .nfl, name: "Cleveland Browns", shortName: "Browns", abbreviation: "CLE", conference: "AFC North", primaryColorHex: "#FF3C00"),
        Team(league: .nfl, name: "Dallas Cowboys", shortName: "Cowboys", abbreviation: "DAL", conference: "NFC East", primaryColorHex: "#003594"),
        Team(league: .nfl, name: "Denver Broncos", shortName: "Broncos", abbreviation: "DEN", conference: "AFC West", primaryColorHex: "#FB4F14"),
        Team(league: .nfl, name: "Detroit Lions", shortName: "Lions", abbreviation: "DET", conference: "NFC North", primaryColorHex: "#0076B6"),
        Team(league: .nfl, name: "Green Bay Packers", shortName: "Packers", abbreviation: "GB", conference: "NFC North", primaryColorHex: "#203731"),
        Team(league: .nfl, name: "Houston Texans", shortName: "Texans", abbreviation: "HOU", conference: "AFC South", primaryColorHex: "#03202F"),
        Team(league: .nfl, name: "Indianapolis Colts", shortName: "Colts", abbreviation: "IND", conference: "AFC South", primaryColorHex: "#002C5F"),
        Team(league: .nfl, name: "Jacksonville Jaguars", shortName: "Jaguars", abbreviation: "JAX", conference: "AFC South", primaryColorHex: "#006778"),
        Team(league: .nfl, name: "Kansas City Chiefs", shortName: "Chiefs", abbreviation: "KC", conference: "AFC West", primaryColorHex: "#E31837"),
        Team(league: .nfl, name: "Las Vegas Raiders", shortName: "Raiders", abbreviation: "LV", conference: "AFC West", primaryColorHex: "#A5ACAF"),
        Team(league: .nfl, name: "Los Angeles Chargers", shortName: "Chargers", abbreviation: "LAC", conference: "AFC West", primaryColorHex: "#0080C6"),
        Team(league: .nfl, name: "Los Angeles Rams", shortName: "Rams", abbreviation: "LAR", conference: "NFC West", primaryColorHex: "#003594"),
        Team(league: .nfl, name: "Miami Dolphins", shortName: "Dolphins", abbreviation: "MIA", conference: "AFC East", primaryColorHex: "#008E97"),
        Team(league: .nfl, name: "Minnesota Vikings", shortName: "Vikings", abbreviation: "MIN", conference: "NFC North", primaryColorHex: "#4F2683"),
        Team(league: .nfl, name: "New England Patriots", shortName: "Patriots", abbreviation: "NE", conference: "AFC East", primaryColorHex: "#002244"),
        Team(league: .nfl, name: "New Orleans Saints", shortName: "Saints", abbreviation: "NO", conference: "NFC South", primaryColorHex: "#D3BC8D"),
        Team(league: .nfl, name: "New York Giants", shortName: "Giants", abbreviation: "NYG", conference: "NFC East", primaryColorHex: "#0B2265"),
        Team(league: .nfl, name: "New York Jets", shortName: "Jets", abbreviation: "NYJ", conference: "AFC East", primaryColorHex: "#125740"),
        Team(league: .nfl, name: "Philadelphia Eagles", shortName: "Eagles", abbreviation: "PHI", conference: "NFC East", primaryColorHex: "#004C54"),
        Team(league: .nfl, name: "Pittsburgh Steelers", shortName: "Steelers", abbreviation: "PIT", conference: "AFC North", primaryColorHex: "#FFB612"),
        Team(league: .nfl, name: "San Francisco 49ers", shortName: "49ers", abbreviation: "SF", conference: "NFC West", primaryColorHex: "#AA0000"),
        Team(league: .nfl, name: "Seattle Seahawks", shortName: "Seahawks", abbreviation: "SEA", conference: "NFC West", primaryColorHex: "#69BE28"),
        Team(league: .nfl, name: "Tampa Bay Buccaneers", shortName: "Buccaneers", abbreviation: "TB", conference: "NFC South", primaryColorHex: "#D50A0A"),
        Team(league: .nfl, name: "Tennessee Titans", shortName: "Titans", abbreviation: "TEN", conference: "AFC South", primaryColorHex: "#4B92DB"),
        Team(league: .nfl, name: "Washington Commanders", shortName: "Commanders", abbreviation: "WSH", conference: "NFC East", primaryColorHex: "#5A1414")
    ]

    // MARK: - MLB (30 Teams)

    static let mlbTeams: [Team] = [
        Team(league: .mlb, name: "Arizona Diamondbacks", shortName: "Diamondbacks", abbreviation: "ARI", conference: "NL West", primaryColorHex: "#A71930"),
        Team(league: .mlb, name: "Athletics", shortName: "Athletics", abbreviation: "ATH", conference: "AL West", primaryColorHex: "#003831"),
        Team(league: .mlb, name: "Atlanta Braves", shortName: "Braves", abbreviation: "ATL", conference: "NL East", primaryColorHex: "#CE1141"),
        Team(league: .mlb, name: "Baltimore Orioles", shortName: "Orioles", abbreviation: "BAL", conference: "AL East", primaryColorHex: "#DF4601"),
        Team(league: .mlb, name: "Boston Red Sox", shortName: "Red Sox", abbreviation: "BOS", conference: "AL East", primaryColorHex: "#BD3039"),
        Team(league: .mlb, name: "Chicago Cubs", shortName: "Cubs", abbreviation: "CHC", conference: "NL Central", primaryColorHex: "#0E3386"),
        Team(league: .mlb, name: "Chicago White Sox", shortName: "White Sox", abbreviation: "CHW", conference: "AL Central", primaryColorHex: "#C4CED4"),
        Team(league: .mlb, name: "Cincinnati Reds", shortName: "Reds", abbreviation: "CIN", conference: "NL Central", primaryColorHex: "#C6011F"),
        Team(league: .mlb, name: "Cleveland Guardians", shortName: "Guardians", abbreviation: "CLE", conference: "AL Central", primaryColorHex: "#E31937"),
        Team(league: .mlb, name: "Colorado Rockies", shortName: "Rockies", abbreviation: "COL", conference: "NL West", primaryColorHex: "#333366"),
        Team(league: .mlb, name: "Detroit Tigers", shortName: "Tigers", abbreviation: "DET", conference: "AL Central", primaryColorHex: "#FA4616"),
        Team(league: .mlb, name: "Houston Astros", shortName: "Astros", abbreviation: "HOU", conference: "AL West", primaryColorHex: "#EB6E1F"),
        Team(league: .mlb, name: "Kansas City Royals", shortName: "Royals", abbreviation: "KC", conference: "AL Central", primaryColorHex: "#004687"),
        Team(league: .mlb, name: "Los Angeles Angels", shortName: "Angels", abbreviation: "LAA", conference: "AL West", primaryColorHex: "#BA0021"),
        Team(league: .mlb, name: "Los Angeles Dodgers", shortName: "Dodgers", abbreviation: "LAD", conference: "NL West", primaryColorHex: "#005A9C"),
        Team(league: .mlb, name: "Miami Marlins", shortName: "Marlins", abbreviation: "MIA", conference: "NL East", primaryColorHex: "#00A3E0"),
        Team(league: .mlb, name: "Milwaukee Brewers", shortName: "Brewers", abbreviation: "MIL", conference: "NL Central", primaryColorHex: "#FFC52F"),
        Team(league: .mlb, name: "Minnesota Twins", shortName: "Twins", abbreviation: "MIN", conference: "AL Central", primaryColorHex: "#002B5C"),
        Team(league: .mlb, name: "New York Mets", shortName: "Mets", abbreviation: "NYM", conference: "NL East", primaryColorHex: "#002D72"),
        Team(league: .mlb, name: "New York Yankees", shortName: "Yankees", abbreviation: "NYY", conference: "AL East", primaryColorHex: "#132448"),
        Team(league: .mlb, name: "Philadelphia Phillies", shortName: "Phillies", abbreviation: "PHI", conference: "NL East", primaryColorHex: "#E81828"),
        Team(league: .mlb, name: "Pittsburgh Pirates", shortName: "Pirates", abbreviation: "PIT", conference: "NL Central", primaryColorHex: "#FDB827"),
        Team(league: .mlb, name: "San Diego Padres", shortName: "Padres", abbreviation: "SD", conference: "NL West", primaryColorHex: "#FFC425"),
        Team(league: .mlb, name: "San Francisco Giants", shortName: "Giants", abbreviation: "SF", conference: "NL West", primaryColorHex: "#FD5A1E"),
        Team(league: .mlb, name: "Seattle Mariners", shortName: "Mariners", abbreviation: "SEA", conference: "AL West", primaryColorHex: "#005C5C"),
        Team(league: .mlb, name: "St. Louis Cardinals", shortName: "Cardinals", abbreviation: "STL", conference: "NL Central", primaryColorHex: "#C41E3A"),
        Team(league: .mlb, name: "Tampa Bay Rays", shortName: "Rays", abbreviation: "TB", conference: "AL East", primaryColorHex: "#8FBCE6"),
        Team(league: .mlb, name: "Texas Rangers", shortName: "Rangers", abbreviation: "TEX", conference: "AL West", primaryColorHex: "#003278"),
        Team(league: .mlb, name: "Toronto Blue Jays", shortName: "Blue Jays", abbreviation: "TOR", conference: "AL East", primaryColorHex: "#134A8E"),
        Team(league: .mlb, name: "Washington Nationals", shortName: "Nationals", abbreviation: "WSH", conference: "NL East", primaryColorHex: "#AB0003")
    ]

    // MARK: - CFB (Power 4, Notre Dame, & Top FBS Programs)

    static let cfbTeams: [Team] = [
        Team(league: .cfb, name: "Air Force Falcons", shortName: "Air Force", abbreviation: "AFA", conference: "Mountain West", primaryColorHex: "#003087"),
        Team(league: .cfb, name: "Alabama Crimson Tide", shortName: "Alabama", abbreviation: "ALA", conference: "SEC", primaryColorHex: "#9E1B32"),
        Team(league: .cfb, name: "Appalachian State Mountaineers", shortName: "App State", abbreviation: "APP", conference: "Sun Belt", primaryColorHex: "#FFCC00"),
        Team(league: .cfb, name: "Arizona Wildcats", shortName: "Arizona", abbreviation: "ARIZ", conference: "Big 12", primaryColorHex: "#CC0033"),
        Team(league: .cfb, name: "Arizona State Sun Devils", shortName: "Arizona State", abbreviation: "ASU", conference: "Big 12", primaryColorHex: "#8C1D40"),
        Team(league: .cfb, name: "Arkansas Razorbacks", shortName: "Arkansas", abbreviation: "ARK", conference: "SEC", primaryColorHex: "#9D2235"),
        Team(league: .cfb, name: "Army Black Knights", shortName: "Army", abbreviation: "ARMY", conference: "American", primaryColorHex: "#D4BF91"),
        Team(league: .cfb, name: "Auburn Tigers", shortName: "Auburn", abbreviation: "AUB", conference: "SEC", primaryColorHex: "#E87722"),
        Team(league: .cfb, name: "Baylor Bears", shortName: "Baylor", abbreviation: "BAY", conference: "Big 12", primaryColorHex: "#154734"),
        Team(league: .cfb, name: "Boise State Broncos", shortName: "Boise State", abbreviation: "BOIS", conference: "Mountain West", primaryColorHex: "#0033A0"),
        Team(league: .cfb, name: "Boston College Eagles", shortName: "Boston College", abbreviation: "BC", conference: "ACC", primaryColorHex: "#98002E"),
        Team(league: .cfb, name: "BYU Cougars", shortName: "BYU", abbreviation: "BYU", conference: "Big 12", primaryColorHex: "#002E5D"),
        Team(league: .cfb, name: "California Golden Bears", shortName: "Cal", abbreviation: "CAL", conference: "ACC", primaryColorHex: "#003262"),
        Team(league: .cfb, name: "Cincinnati Bearcats", shortName: "Cincinnati", abbreviation: "CIN", conference: "Big 12", primaryColorHex: "#E00122"),
        Team(league: .cfb, name: "Clemson Tigers", shortName: "Clemson", abbreviation: "CLEM", conference: "ACC", primaryColorHex: "#F56600"),
        Team(league: .cfb, name: "Colorado Buffaloes", shortName: "Colorado", abbreviation: "COLO", conference: "Big 12", primaryColorHex: "#CFB87C"),
        Team(league: .cfb, name: "Colorado State Rams", shortName: "Colorado State", abbreviation: "CSU", conference: "Mountain West", primaryColorHex: "#1E4D2B"),
        Team(league: .cfb, name: "Duke Blue Devils", shortName: "Duke", abbreviation: "DUKE", conference: "ACC", primaryColorHex: "#003087"),
        Team(league: .cfb, name: "Florida Gators", shortName: "Florida", abbreviation: "FLA", conference: "SEC", primaryColorHex: "#0021A5"),
        Team(league: .cfb, name: "Florida State Seminoles", shortName: "Florida State", abbreviation: "FSU", conference: "ACC", primaryColorHex: "#782F40"),
        Team(league: .cfb, name: "Fresno State Bulldogs", shortName: "Fresno State", abbreviation: "FRES", conference: "Mountain West", primaryColorHex: "#DB0032"),
        Team(league: .cfb, name: "Georgia Bulldogs", shortName: "Georgia", abbreviation: "UGA", conference: "SEC", primaryColorHex: "#BA0C2F"),
        Team(league: .cfb, name: "Georgia Tech Yellow Jackets", shortName: "Georgia Tech", abbreviation: "GT", conference: "ACC", primaryColorHex: "#B3A369"),
        Team(league: .cfb, name: "Houston Cougars", shortName: "Houston", abbreviation: "HOU", conference: "Big 12", primaryColorHex: "#C8102E"),
        Team(league: .cfb, name: "Illinois Fighting Illini", shortName: "Illinois", abbreviation: "ILL", conference: "Big Ten", primaryColorHex: "#E84A27"),
        Team(league: .cfb, name: "Indiana Hoosiers", shortName: "Indiana", abbreviation: "IU", conference: "Big Ten", primaryColorHex: "#990000"),
        Team(league: .cfb, name: "Iowa Hawkeyes", shortName: "Iowa", abbreviation: "IOWA", conference: "Big Ten", primaryColorHex: "#FFCD00"),
        Team(league: .cfb, name: "Iowa State Cyclones", shortName: "Iowa State", abbreviation: "ISU", conference: "Big 12", primaryColorHex: "#C8102E"),
        Team(league: .cfb, name: "James Madison Dukes", shortName: "James Madison", abbreviation: "JMU", conference: "Sun Belt", primaryColorHex: "#450084"),
        Team(league: .cfb, name: "Kansas Jayhawks", shortName: "Kansas", abbreviation: "KU", conference: "Big 12", primaryColorHex: "#0051BA"),
        Team(league: .cfb, name: "Kansas State Wildcats", shortName: "Kansas State", abbreviation: "KSU", conference: "Big 12", primaryColorHex: "#512888"),
        Team(league: .cfb, name: "Kentucky Wildcats", shortName: "Kentucky", abbreviation: "UK", conference: "SEC", primaryColorHex: "#0033A0"),
        Team(league: .cfb, name: "Liberty Flames", shortName: "Liberty", abbreviation: "LIB", conference: "C-USA", primaryColorHex: "#002D62"),
        Team(league: .cfb, name: "Louisville Cardinals", shortName: "Louisville", abbreviation: "LOU", conference: "ACC", primaryColorHex: "#AD0000"),
        Team(league: .cfb, name: "LSU Tigers", shortName: "LSU", abbreviation: "LSU", conference: "SEC", primaryColorHex: "#461D7C"),
        Team(league: .cfb, name: "Maryland Terrapins", shortName: "Maryland", abbreviation: "MD", conference: "Big Ten", primaryColorHex: "#E03A3E"),
        Team(league: .cfb, name: "Memphis Tigers", shortName: "Memphis", abbreviation: "MEM", conference: "American", primaryColorHex: "#003087"),
        Team(league: .cfb, name: "Miami Hurricanes", shortName: "Miami", abbreviation: "MIA", conference: "ACC", primaryColorHex: "#F47321"),
        Team(league: .cfb, name: "Michigan Wolverines", shortName: "Michigan", abbreviation: "MICH", conference: "Big Ten", primaryColorHex: "#00274C"),
        Team(league: .cfb, name: "Michigan State Spartans", shortName: "Michigan State", abbreviation: "MSU", conference: "Big Ten", primaryColorHex: "#18453B"),
        Team(league: .cfb, name: "Minnesota Golden Gophers", shortName: "Minnesota", abbreviation: "MINN", conference: "Big Ten", primaryColorHex: "#7A0019"),
        Team(league: .cfb, name: "Mississippi State Bulldogs", shortName: "Mississippi State", abbreviation: "MSST", conference: "SEC", primaryColorHex: "#660000"),
        Team(league: .cfb, name: "Missouri Tigers", shortName: "Missouri", abbreviation: "MIZ", conference: "SEC", primaryColorHex: "#F1B82D"),
        Team(league: .cfb, name: "Navy Midshipmen", shortName: "Navy", abbreviation: "NAVY", conference: "American", primaryColorHex: "#00205B"),
        Team(league: .cfb, name: "NC State Wolfpack", shortName: "NC State", abbreviation: "NCST", conference: "ACC", primaryColorHex: "#CC0000"),
        Team(league: .cfb, name: "Nebraska Cornhuskers", shortName: "Nebraska", abbreviation: "NEB", conference: "Big Ten", primaryColorHex: "#E41C38"),
        Team(league: .cfb, name: "North Carolina Tar Heels", shortName: "North Carolina", abbreviation: "UNC", conference: "ACC", primaryColorHex: "#7BAFD4"),
        Team(league: .cfb, name: "Northwestern Wildcats", shortName: "Northwestern", abbreviation: "NW", conference: "Big Ten", primaryColorHex: "#4E2A84"),
        Team(league: .cfb, name: "Notre Dame Fighting Irish", shortName: "Notre Dame", abbreviation: "ND", conference: "Independent", primaryColorHex: "#0C2340"),
        Team(league: .cfb, name: "Ohio State Buckeyes", shortName: "Ohio State", abbreviation: "OSU", conference: "Big Ten", primaryColorHex: "#BB0000"),
        Team(league: .cfb, name: "Oklahoma Sooners", shortName: "Oklahoma", abbreviation: "OU", conference: "SEC", primaryColorHex: "#841617"),
        Team(league: .cfb, name: "Oklahoma State Cowboys", shortName: "Oklahoma State", abbreviation: "OKST", conference: "Big 12", primaryColorHex: "#FF7300"),
        Team(league: .cfb, name: "Ole Miss Rebels", shortName: "Ole Miss", abbreviation: "MISS", conference: "SEC", primaryColorHex: "#CE1126"),
        Team(league: .cfb, name: "Oregon Ducks", shortName: "Oregon", abbreviation: "ORE", conference: "Big Ten", primaryColorHex: "#154733"),
        Team(league: .cfb, name: "Oregon State Beavers", shortName: "Oregon State", abbreviation: "ORST", conference: "Pac-12", primaryColorHex: "#DC4405"),
        Team(league: .cfb, name: "Penn State Nittany Lions", shortName: "Penn State", abbreviation: "PSU", conference: "Big Ten", primaryColorHex: "#041E42"),
        Team(league: .cfb, name: "Pittsburgh Panthers", shortName: "Pitt", abbreviation: "PITT", conference: "ACC", primaryColorHex: "#003594"),
        Team(league: .cfb, name: "Purdue Boilermakers", shortName: "Purdue", abbreviation: "PUR", conference: "Big Ten", primaryColorHex: "#CEB888"),
        Team(league: .cfb, name: "Rutgers Scarlet Knights", shortName: "Rutgers", abbreviation: "RUTG", conference: "Big Ten", primaryColorHex: "#CC0033"),
        Team(league: .cfb, name: "San Diego State Aztecs", shortName: "San Diego State", abbreviation: "SDSU", conference: "Mountain West", primaryColorHex: "#A6192E"),
        Team(league: .cfb, name: "SMU Mustangs", shortName: "SMU", abbreviation: "SMU", conference: "ACC", primaryColorHex: "#CC0035"),
        Team(league: .cfb, name: "South Carolina Gamecocks", shortName: "South Carolina", abbreviation: "SC", conference: "SEC", primaryColorHex: "#73000A"),
        Team(league: .cfb, name: "South Florida Bulls", shortName: "USF", abbreviation: "USF", conference: "American", primaryColorHex: "#006747"),
        Team(league: .cfb, name: "Stanford Cardinal", shortName: "Stanford", abbreviation: "STAN", conference: "ACC", primaryColorHex: "#8C1515"),
        Team(league: .cfb, name: "Syracuse Orange", shortName: "Syracuse", abbreviation: "SYR", conference: "ACC", primaryColorHex: "#F76900"),
        Team(league: .cfb, name: "TCU Horned Frogs", shortName: "TCU", abbreviation: "TCU", conference: "Big 12", primaryColorHex: "#4D1979"),
        Team(league: .cfb, name: "Tennessee Volunteers", shortName: "Tennessee", abbreviation: "TENN", conference: "SEC", primaryColorHex: "#FF8200"),
        Team(league: .cfb, name: "Texas Longhorns", shortName: "Texas", abbreviation: "TEX", conference: "SEC", primaryColorHex: "#BF5700"),
        Team(league: .cfb, name: "Texas A&M Aggies", shortName: "Texas A&M", abbreviation: "TA&M", conference: "SEC", primaryColorHex: "#500000"),
        Team(league: .cfb, name: "Texas Tech Red Raiders", shortName: "Texas Tech", abbreviation: "TTU", conference: "Big 12", primaryColorHex: "#CC0000"),
        Team(league: .cfb, name: "Toledo Rockets", shortName: "Toledo", abbreviation: "TOL", conference: "MAC", primaryColorHex: "#15397F"),
        Team(league: .cfb, name: "Tulane Green Wave", shortName: "Tulane", abbreviation: "TULN", conference: "American", primaryColorHex: "#006747"),
        Team(league: .cfb, name: "UCF Knights", shortName: "UCF", abbreviation: "UCF", conference: "Big 12", primaryColorHex: "#BA9B37"),
        Team(league: .cfb, name: "UCLA Bruins", shortName: "UCLA", abbreviation: "UCLA", conference: "Big Ten", primaryColorHex: "#2D68C4"),
        Team(league: .cfb, name: "UConn Huskies", shortName: "UConn", abbreviation: "CONN", conference: "Independent", primaryColorHex: "#000E2F"),
        Team(league: .cfb, name: "UNLV Rebels", shortName: "UNLV", abbreviation: "UNLV", conference: "Mountain West", primaryColorHex: "#CF0A2C"),
        Team(league: .cfb, name: "USC Trojans", shortName: "USC", abbreviation: "USC", conference: "Big Ten", primaryColorHex: "#990000"),
        Team(league: .cfb, name: "Utah Utes", shortName: "Utah", abbreviation: "UTAH", conference: "Big 12", primaryColorHex: "#CC0000"),
        Team(league: .cfb, name: "UTSA Roadrunners", shortName: "UTSA", abbreviation: "UTSA", conference: "American", primaryColorHex: "#F15A22"),
        Team(league: .cfb, name: "Vanderbilt Commodores", shortName: "Vanderbilt", abbreviation: "VAN", conference: "SEC", primaryColorHex: "#866D4B"),
        Team(league: .cfb, name: "Virginia Cavaliers", shortName: "Virginia", abbreviation: "UVA", conference: "ACC", primaryColorHex: "#232D4B"),
        Team(league: .cfb, name: "Virginia Tech Hokies", shortName: "Virginia Tech", abbreviation: "VT", conference: "ACC", primaryColorHex: "#630031"),
        Team(league: .cfb, name: "Wake Forest Demon Deacons", shortName: "Wake Forest", abbreviation: "WAKE", conference: "ACC", primaryColorHex: "#9E7E38"),
        Team(league: .cfb, name: "Washington Huskies", shortName: "Washington", abbreviation: "WASH", conference: "Big Ten", primaryColorHex: "#4B2E83"),
        Team(league: .cfb, name: "Washington State Cougars", shortName: "Washington State", abbreviation: "WSU", conference: "Pac-12", primaryColorHex: "#981E32"),
        Team(league: .cfb, name: "West Virginia Mountaineers", shortName: "West Virginia", abbreviation: "WVU", conference: "Big 12", primaryColorHex: "#002855"),
        Team(league: .cfb, name: "Wisconsin Badgers", shortName: "Wisconsin", abbreviation: "WIS", conference: "Big Ten", primaryColorHex: "#C5050C")
    ]
}
