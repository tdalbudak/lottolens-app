import UserNotifications
import Foundation

class NotificationManager {
    static let shared = NotificationManager()

    func requestPermission() async {
        try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
    }

    // MARK: - Draw result check (2h after draw)
    func scheduleDrawCheck(for ticket: LotteryTicket) {
        guard let drawDate = ticket.drawDate else { return }
        let checkDate = drawDate.addingTimeInterval(2 * 3600)
        guard checkDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = ls("Check your \(ticket.game.rawValue) ticket!", "¡Revisa tu boleto de \(ticket.game.rawValue)!")
        content.body  = ls("Results are in. Tap to see if you won.", "Los resultados están listos. Toca para ver si ganaste.")
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: checkDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let req = UNNotificationRequest(identifier: "drawcheck.\(ticket.id)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    // MARK: - Jackpot alert (daily at 9 AM on draw days)
    func scheduleJackpotAlert(game: LotteryGame, threshold: Int) {
        let content = UNMutableNotificationContent()
        content.title = ls("Draw Alert — \(game.rawValue)", "Alerta de sorteo — \(game.rawValue)")
        content.body  = game == .cash4Life
            ? ls("Cash4Life draws tonight — check your tickets!", "¡Cash4Life sortea esta noche — revisa tus boletos!")
            : ls("\(game.rawValue) jackpot may exceed $\(threshold)M. Time to play!", "El premio mayor de \(game.rawValue) puede superar $\(threshold)M. ¡A jugar!")
        content.sound = .default

        var comps = DateComponents()
        comps.hour = 9; comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let req = UNNotificationRequest(identifier: "jackpot.\(game.rawValue)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    // MARK: - 5-min pre-draw notifications
    func schedulePreDrawNotifications() {
        // Powerball: Mon/Wed/Sat 10:54 PM ET (draw at 10:59 PM)
        schedulePreDraw(game: .powerball,    weekdays: [2, 4, 7], hour: 22, minute: 54)
        // Mega Millions: Tue/Fri 10:55 PM ET (draw at 11:00 PM)
        schedulePreDraw(game: .megaMillions, weekdays: [3, 6],    hour: 22, minute: 55)
        // Cash4Life: Daily 8:55 PM ET (draw at 9:00 PM)
        schedulePreDraw(game: .cash4Life,    weekdays: nil,       hour: 20, minute: 55)
    }

    private func schedulePreDraw(game: LotteryGame, weekdays: [Int]?, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = ls("Draw in 5 minutes — \(game.rawValue)", "Sorteo en 5 minutos — \(game.rawValue)")
        content.body  = ls("Results announced soon. Got your ticket ready?",
                           "Resultados en breve. ¿Tienes tu boleto listo?")
        content.sound = .default

        let days = weekdays ?? [1, 2, 3, 4, 5, 6, 7]
        for weekday in days {
            var comps = DateComponents()
            comps.weekday = weekday
            comps.hour    = hour
            comps.minute  = minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let req = UNNotificationRequest(
                identifier: "predraw.\(game.rawValue).\(weekday)",
                content: content, trigger: trigger
            )
            UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
        }
    }

    // MARK: - Daily Cash4Life reminder (8 PM daily)
    func scheduleDailyDrawReminder() {
        let content = UNMutableNotificationContent()
        content.title = ls("Cash4Life draws tonight!", "¡Cash4Life sortea esta noche!")
        content.body  = ls("Scan your ticket or enter numbers to track tonight's result.",
                           "Escanea tu boleto o ingresa tus números para seguir el resultado.")
        content.sound = .default

        var comps = DateComponents()
        comps.hour = 20; comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let req = UNNotificationRequest(identifier: "daily.cash4life", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    // MARK: - Upsell notification (weekly, non-subscribers)
    func scheduleUpsellNotification() {
        let content = UNMutableNotificationContent()
        content.title = ls("Your free scans are up 🎯", "Se acabaron tus escaneos gratis 🎯")
        content.body  = ls("Go Pro to scan unlimited tickets and never miss a win.",
                           "Hazte Pro para escanear boletos ilimitados y nunca perder un premio.")
        content.sound = .default

        // Every Sunday at 10 AM
        var comps = DateComponents()
        comps.weekday = 1; comps.hour = 10; comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let req = UNNotificationRequest(identifier: "upsell.weekly", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    func cancelUpsellNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["upsell.weekly"])
    }
}
