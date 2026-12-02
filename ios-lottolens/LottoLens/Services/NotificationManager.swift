import UserNotifications
import Foundation

class NotificationManager {
    static let shared = NotificationManager()

    func requestPermission() async {
        try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    func scheduleDrawCheck(for ticket: LotteryTicket) {
        guard let drawDate = ticket.drawDate else { return }
        // Notify 2 hours after draw
        let checkDate = drawDate.addingTimeInterval(2 * 3600)
        guard checkDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Check your \(ticket.game.rawValue) ticket!"
        content.body = "Results are in. Tap to see if you won."
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: checkDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: "drawcheck.\(ticket.id)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    func scheduleJackpotAlert(game: LotteryGame, threshold: Int) {
        // Jackpot alert fires at 9 AM on draw days
        // Powerball: Mon/Wed/Sat — Mega Millions: Tue/Fri
        let content = UNMutableNotificationContent()
        content.title = "Jackpot Alert!"
        content.body = "\(game.rawValue) jackpot may exceed $\(threshold)M. Time to play!"
        content.sound = .default

        var comps = DateComponents()
        comps.hour = 9
        comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: "jackpot.\(game.rawValue)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
