import SwiftUI

@main
struct LottoLensApp: App {
    @State private var store    = LottoStore()
    @State private var subs     = SubscriptionManager.shared
    @State private var settings = AppSettings.shared
    @AppStorage("ll.onboarded") private var onboarded = false

    var body: some Scene {
        WindowGroup {
            Group {
                if onboarded {
                    ContentView()
                } else {
                    OnboardingFlow(onboarded: $onboarded)
                }
            }
            .environment(store)
            .environment(subs)
            .environment(settings)
            .preferredColorScheme(settings.scheme.cs)
            .onAppear {
                // Schedule upsell for non-subscribers; cancel if already Pro
                if subs.isPro {
                    NotificationManager.shared.cancelUpsellNotification()
                } else {
                    Task {
                        await NotificationManager.shared.requestPermission()
                        NotificationManager.shared.scheduleUpsellNotification()
                        NotificationManager.shared.schedulePreDrawNotifications()
                    }
                }
            }
        }
    }
}
