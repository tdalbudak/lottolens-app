import Foundation
import SwiftUI

@Observable
class LottoStore {
    var tickets: [LotteryTicket] = [] {
        didSet { save() }
    }
    var scanCount: Int = 0 {
        didSet { UserDefaults.standard.set(scanCount, forKey: "ll.scanCount") }
    }
    var jackpotThreshold: Int = 500 {  // millions
        didSet { UserDefaults.standard.set(jackpotThreshold, forKey: "ll.jackpotThreshold") }
    }
    var streak: Int = 0 {
        didSet { UserDefaults.standard.set(streak, forKey: "ll.streak") }
    }

    // Computed
    var totalWon: Int { tickets.compactMap(\.matchResult?.prizeAmount).reduce(0, +) }
    var pendingTickets: [LotteryTicket] { tickets.filter { $0.status == .pendingDraw } }
    var pastTickets: [LotteryTicket] { tickets.filter { $0.status != .pendingDraw } }
    var freeScanLeft: Int { max(0, 2 - scanCount) }

    init() { load() }

    func addTicket(_ ticket: LotteryTicket) {
        tickets.insert(ticket, at: 0)
        scanCount += 1
        NotificationManager.shared.scheduleDrawCheck(for: ticket)
    }

    func deleteTicket(id: UUID) {
        tickets.removeAll { $0.id == id }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(tickets) {
            UserDefaults.standard.set(data, forKey: "ll.tickets")
        }
    }
    private func load() {
        scanCount = UserDefaults.standard.integer(forKey: "ll.scanCount")
        jackpotThreshold = UserDefaults.standard.integer(forKey: "ll.jackpotThreshold").nonZero ?? 500
        streak = UserDefaults.standard.integer(forKey: "ll.streak")
        if let data = UserDefaults.standard.data(forKey: "ll.tickets"),
           let saved = try? JSONDecoder().decode([LotteryTicket].self, from: data) {
            tickets = saved
        }
    }
}

extension Int {
    var nonZero: Int? { self == 0 ? nil : self }
}
