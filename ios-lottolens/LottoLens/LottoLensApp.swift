import SwiftUI

@main
struct LottoLensApp: App {
    @State private var store = LottoStore()
    @State private var subs = SubscriptionManager.shared
    @AppStorage("ll.onboarded") private var onboarded = false

    var body: some Scene {
        WindowGroup {
            if onboarded {
                ContentView()
                    .environment(store)
                    .environment(subs)
            } else {
                OnboardingFlow(onboarded: $onboarded)
                    .environment(store)
                    .environment(subs)
            }
        }
    }
}
