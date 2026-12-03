import Foundation

actor DrawService {
    static let shared = DrawService()

    private var cache: [LotteryGame: [DrawResult]] = [:]
    private var lastFetch: [LotteryGame: Date] = [:]
    private let cacheTTL: TimeInterval = 3600 // 1 hour

    // NY Open Data endpoints (no API key required)
    private func endpoint(for game: LotteryGame) -> URL? {
        switch game {
        case .powerball:
            return URL(string: "https://data.ny.gov/resource/d6yy-54nr.json?$order=draw_date+DESC&$limit=50")
        case .megaMillions:
            return URL(string: "https://data.ny.gov/resource/5xaw-6ayf.json?$order=draw_date+DESC&$limit=50")
        case .cash4Life:
            return URL(string: "https://data.ny.gov/resource/kwxv-fwze.json?$limit=100&$order=draw_date%20DESC")
        case .luckyForLife:
            return URL(string: "https://data.ny.gov/resource/8dp5-7iip.json?$order=draw_date+DESC&$limit=50")
        }
    }

    func fetchResults(for game: LotteryGame) async throws -> [DrawResult] {
        // Return cache if fresh
        if let cached = cache[game],
           let fetched = lastFetch[game],
           Date().timeIntervalSince(fetched) < cacheTTL {
            return cached
        }

        guard let url = endpoint(for: game) else { return [] }

        let (data, _) = try await URLSession.shared.data(from: url)
        let results = try parse(data: data, game: game)
        cache[game] = results
        lastFetch[game] = Date()
        return results
    }

    func latestResult(for game: LotteryGame) async -> DrawResult? {
        try? await fetchResults(for: game).first
    }

    // MARK: Match ticket against results
    func checkTicket(_ ticket: LotteryTicket) async -> LotteryTicket {
        guard let result = await latestResult(for: ticket.game) else { return ticket }
        var updated = ticket
        updated.matchResult = bestMatch(lines: ticket.lines, against: result, game: ticket.game)
        updated.status = (updated.matchResult?.prizeAmount ?? 0) > 0 ? .won : .noWin
        return updated
    }

    private func bestMatch(lines: [[Int]], against result: DrawResult, game: LotteryGame) -> MatchResult {
        var best = MatchResult(prizeAmount: 0, matchedMain: 0, matchedPower: false, prizeLabel: "No Win", drawDate: result.drawDate)
        for line in lines {
            guard line.count == 6 else { continue }
            let main = Array(line.prefix(5))
            let power = line[5]
            let matchMain = Set(main).intersection(Set(result.numbers)).count
            let matchPower = power == result.powerNumber
            let (amount, label) = prize(matchMain: matchMain, matchPower: matchPower, game: game)
            if amount > best.prizeAmount {
                best = MatchResult(prizeAmount: amount, matchedMain: matchMain, matchedPower: matchPower, prizeLabel: label, drawDate: result.drawDate)
            }
        }
        return best
    }

    // Official prize tables
    private func prize(matchMain: Int, matchPower: Bool, game: LotteryGame) -> (Int, String) {
        switch game {
        case .powerball:
            switch (matchMain, matchPower) {
            case (5, true):  return (0, "Jackpot!")
            case (5, false): return (1_000_000, "$1,000,000")
            case (4, true):  return (50_000, "$50,000")
            case (4, false): return (100, "$100")
            case (3, true):  return (100, "$100")
            case (3, false): return (7, "$7")
            case (2, true):  return (7, "$7")
            case (1, true):  return (4, "$4")
            case (0, true):  return (4, "$4")
            default:         return (0, "No Win")
            }
        case .megaMillions:
            switch (matchMain, matchPower) {
            case (5, true):  return (0, "Jackpot!")
            case (5, false): return (1_000_000, "$1,000,000")
            case (4, true):  return (10_000, "$10,000")
            case (4, false): return (500, "$500")
            case (3, true):  return (200, "$200")
            case (3, false): return (10, "$10")
            case (2, true):  return (10, "$10")
            case (1, true):  return (4, "$4")
            case (0, true):  return (2, "$2")
            default:         return (0, "No Win")
            }
        default:
            switch matchMain {
            case 5: return (0, "Jackpot!")
            case 4: return (500, "$500")
            case 3: return (20, "$20")
            case 2: return (4, "$4")
            default: return (0, "No Win")
            }
        }
    }

    // MARK: - JSON parsing
    private func parse(data: Data, game: LotteryGame) throws -> [DrawResult] {
        let json = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] ?? []
        return json.compactMap { dict -> DrawResult? in
            switch game {
            case .powerball:
                return parsePowerball(dict)
            case .megaMillions:
                return parseMegaMillions(dict)
            case .cash4Life:
                return parseCash4Life(dict)
            default:
                return parseGeneric(dict, game: game)
            }
        }
    }

    private func parsePowerball(_ d: [String: Any]) -> DrawResult? {
        guard let dateStr = d["draw_date"] as? String,
              let date = isoDate(dateStr),
              let nums = d["winning_numbers"] as? String else { return nil }
        let parts = nums.split(separator: " ").compactMap { Int($0) }
        guard parts.count == 6 else { return nil }
        return DrawResult(game: .powerball, drawDate: date, numbers: Array(parts.prefix(5)), powerNumber: parts[5])
    }

    private func parseMegaMillions(_ d: [String: Any]) -> DrawResult? {
        guard let dateStr = d["draw_date"] as? String,
              let date = isoDate(dateStr),
              let nums = d["winning_numbers"] as? String,
              let megaBallStr = d["mega_ball"] as? String,
              let megaBall = Int(megaBallStr) else { return nil }
        let main = nums.split(separator: " ").compactMap { Int($0) }
        guard main.count == 5 else { return nil }
        return DrawResult(game: .megaMillions, drawDate: date, numbers: main, powerNumber: megaBall)
    }

    private func parseCash4Life(_ d: [String: Any]) -> DrawResult? {
        guard let dateStr = d["draw_date"] as? String,
              let date = isoDate(dateStr),
              let nums = d["winning_numbers"] as? String,
              let cashBallStr = d["cash_ball"] as? String,
              let cashBall = Int(cashBallStr) else { return nil }
        let main = nums.split(separator: " ").compactMap { Int($0) }
        guard main.count == 5 else { return nil }
        return DrawResult(game: .cash4Life, drawDate: date, numbers: main, powerNumber: cashBall)
    }

    private func parseGeneric(_ d: [String: Any], game: LotteryGame) -> DrawResult? {
        guard let dateStr = d["draw_date"] as? String,
              let date = isoDate(dateStr),
              let nums = d["winning_numbers"] as? String else { return nil }
        let parts = nums.split(separator: " ").compactMap { Int($0) }
        guard parts.count >= 6 else { return nil }
        return DrawResult(game: game, drawDate: date, numbers: Array(parts.prefix(5)), powerNumber: parts[5])
    }

    private func isoDate(_ s: String) -> Date? {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        for fmt in ["yyyy-MM-dd'T'HH:mm:ss.SSS", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd"] {
            df.dateFormat = fmt
            if let d = df.date(from: s) { return d }
        }
        return nil
    }
}
