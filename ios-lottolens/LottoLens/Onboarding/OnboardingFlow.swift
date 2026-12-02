import SwiftUI

struct OnboardingFlow: View {
    @Binding var onboarded: Bool
    @State private var page = 0
    @State private var showPaywall = false
    @Environment(SubscriptionManager.self) private var subs

    private let pages: [(icon: String, title: String, body: String)] = [
        ("viewfinder.circle.fill",
         "Scan Any Lottery Ticket",
         "Point your camera at a Powerball, Mega Millions, Cash4Life or Lucky for Life ticket. We check the results instantly."),
        ("trophy.fill",
         "Never Miss a Win",
         "Save your tickets before the draw. We notify you the moment results are in — no more forgotten winners."),
        ("sparkles",
         "Smart Picks That Balance Odds",
         "Generate balanced number combinations based on frequency analysis. Play smarter, not just lucky."),
    ]

    var body: some View {
        ZStack {
            L.bg.ignoresSafeArea()
            // Subtle radial glow
            RadialGradient(colors: [L.green.opacity(0.12), .clear],
                           center: .center, startRadius: 0, endRadius: 400)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip
                HStack {
                    Spacer()
                    Button("Skip") {
                        onboarded = true
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(L.inkSoft)
                    .padding(20)
                }

                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { i in
                        pageView(pages[i]).tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(maxHeight: .infinity)

                // Dots
                HStack(spacing: 8) {
                    ForEach(pages.indices, id: \.self) { i in
                        Capsule()
                            .fill(i == page ? L.green : L.hairline)
                            .frame(width: i == page ? 20 : 7, height: 7)
                    }
                }
                .animation(.snappy, value: page)
                .padding(.bottom, 24)

                // CTA
                Button(page < pages.count - 1 ? "Next" : "Get Started") {
                    if page < pages.count - 1 {
                        withAnimation(.snappy) { page += 1 }
                    } else {
                        showPaywall = true
                    }
                }
                .buttonStyle(GreenButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallView {
                onboarded = true
                showPaywall = false
            }
        }
    }

    private func pageView(_ p: (icon: String, title: String, body: String)) -> some View {
        VStack(spacing: 28) {
            Spacer()
            ZStack {
                Circle().fill(L.green.opacity(0.15)).frame(width: 130, height: 130)
                Circle().fill(L.green.opacity(0.08)).frame(width: 160, height: 160)
                Image(systemName: p.icon)
                    .font(.system(size: 56, weight: .semibold))
                    .foregroundStyle(L.green)
            }
            VStack(spacing: 14) {
                Text(p.title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(L.ink)
                    .multilineTextAlignment(.center)
                Text(p.body)
                    .font(.system(size: 16))
                    .foregroundStyle(L.inkSoft)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            Spacer()
        }
    }
}
