import Foundation

enum LotteryGame: String, Codable, CaseIterable, Identifiable {
    case powerball = "Powerball"
    case megaMillions = "Mega Millions"
    case cash4Life = "Cash4Life"
    case luckyForLife = "Lucky for Life"

    var id: String { rawValue }

    var mainCount: Int {
        switch self {
        case .powerball: return 5
        case .megaMillions: return 5
        case .cash4Life: return 5
        case .luckyForLife: return 5
        }
    }
    var mainRange: ClosedRange<Int> {
        switch self {
        case .powerball: return 1...69
        case .megaMillions: return 1...70
        case .cash4Life: return 1...60
        case .luckyForLife: return 1...48
        }
    }
    var powerRange: ClosedRange<Int> {
        switch self {
        case .powerball: return 1...26
        case .megaMillions: return 1...25
        case .cash4Life: return 1...4
        case .luckyForLife: return 1...18
        }
    }
    var powerLabel: String {
        switch self {
        case .powerball: return "Powerball"
        case .megaMillions: return "Mega Ball"
        case .cash4Life: return "Cash Ball"
        case .luckyForLife: return "Lucky Ball"
        }
    }
    var color: String {
        switch self {
        case .powerball: return "red"
        case .megaMillions: return "gold"
        case .cash4Life: return "blue"
        case .luckyForLife: return "purple"
        }
    }
}

struct LotteryTicket: Identifiable, Codable {
    var id: UUID = UUID()
    var game: LotteryGame
    var lines: [[Int]]        // each line: 5 main + 1 power
    var drawDate: Date?       // next draw date at time of save
    var savedDate: Date = Date()
    var matchResult: MatchResult?
    var status: TicketStatus = .pendingDraw

    enum TicketStatus: String, Codable {
        case pendingDraw, checked, won, noWin
    }
}

struct MatchResult: Codable {
    var prizeAmount: Int       // 0 = no win
    var matchedMain: Int
    var matchedPower: Bool
    var prizeLabel: String
    var drawDate: Date
}

struct DrawResult: Identifiable, Codable {
    var id: UUID = UUID()
    var game: LotteryGame
    var drawDate: Date
    var numbers: [Int]        // 5 main numbers
    var powerNumber: Int
    var jackpot: String?      // "312M" etc., optional
}

struct PickCombo: Identifiable {
    var id = UUID()
    var numbers: [Int]
    var powerNumber: Int
}
