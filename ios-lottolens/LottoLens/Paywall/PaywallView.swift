import SwiftUI
import StoreKit

struct PaywallView: View {
    var onClose: () -> Void
    @Environment(SubscriptionManager.self) private var subs
    @State private var selected = SubscriptionManager.yearlyID

    private struct Plan: Identifiable {
        let id: String
        let period: String
        let price: String
        let sub: String?
        let badge: String?
        let hasTrial: Bool
    }

    private let plans: [Plan] = [
        Plan(id: SubscriptionManager.weeklyID,   period: "7 DAYS",    price: "$6.99",  sub: "$6.99/wk",  badge: nil,          hasTrial: false),
        Plan(id: SubscriptionManager.yearlyID,   period: "12 MONTHS", price: "$29.99", sub: "$2.49/mo",  badge: "BEST VALUE", hasTrial: true),
        Plan(id: SubscriptionManager.lifetimeID, period: "LIFETIME",  price: "$59.99", sub: "One-time",  badge: nil,          hasTrial: false),
    ]

    var body: some View {
        ZStack {
            L.bg.ignoresSafeArea()
            RadialGradient(colors: [L.green.opacity(0.10), .clear], center: .top, startRadius: 0, endRadius: 350).ignoresSafeArea()

            VStack(spacing: 0) {
                // X button
                HStack {
                    Spacer()
                    Button { onClose() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(L.inkSoft)
                    }
                    .padding(20)
                }

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 28) {
                        // Header
                        VStack(spacing: 10) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(L.gold)
                            Text("Lotto Scan Pro")
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(L.ink)
                            Text("Unlimited scans · Ticket tracking\n& jackpot alerts")
                                .font(.system(size: 16))
                                .foregroundStyle(L.inkSoft)
                                .multilineTextAlignment(.center)
                        }

                        // Feature list
                        VStack(spacing: 12) {
                            featureRow("Unlimited ticket scans", icon: "infinity")
                            featureRow("Draw result notifications", icon: "bell.fill")
                            featureRow("Jackpot threshold alerts", icon: "alarm.fill")
                            featureRow("Unlimited Smart Picks", icon: "sparkles")
                            featureRow("Full stats & history", icon: "chart.bar.fill")
                        }
                        .lCard()

                        // 3 plan cards
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(plans) { plan in
                                planCard(plan)
                            }
                        }

                        // Subscribe button
                        Button {
                            Task { await subs.purchase(productID: selected) }
                        } label: {
                            Group {
                                if subs.isLoading {
                                    ProgressView().tint(.black)
                                } else {
                                    Text(selected == SubscriptionManager.yearlyID
                                         ? "Start 3-Day Free Trial"
                                         : "Subscribe Now")
                                }
                            }
                        }
                        .buttonStyle(GreenButtonStyle())

                        // Restore / Legal
                        Button("Restore Purchases") {
                            Task { await subs.restore() }
                        }
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(L.inkSoft)

                        HStack(spacing: 16) {
                            Link("Terms", destination: URL(string: "https://tdalbudak.github.io/lottolens-app/terms.html")!)
                            Link("Privacy", destination: URL(string: "https://tdalbudak.github.io/lottolens-app/privacy.html")!)
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(L.inkSoft)

                        Text("Subscriptions auto-renew unless cancelled 24h before renewal. Manage in Settings > Apple ID > Subscriptions.")
                            .font(.system(size: 11))
                            .foregroundStyle(L.inkSoft.opacity(0.7))
                            .multilineTextAlignment(.center)
                    }
                    .padding(20)
                }
            }
        }
        .alert("", isPresented: Binding(get: { subs.message != nil }, set: { if !$0 { subs.message = nil }})) {
            Button("OK") { subs.message = nil }
        } message: {
            Text(subs.message ?? "")
        }
    }

    private func planCard(_ plan: Plan) -> some View {
        let isSelected = selected == plan.id
        let isElevated = plan.badge != nil
        return Button { selected = plan.id } label: {
            VStack(spacing: 8) {
                if let badge = plan.badge {
                    Text(badge)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(L.green, in: .capsule)
                } else {
                    Color.clear.frame(height: 20)
                }
                Text(plan.period)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(L.inkSoft)
                Text(plan.price)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(L.ink)
                if let s = plan.sub {
                    Text(s)
                        .font(.system(size: 11))
                        .foregroundStyle(L.inkSoft)
                }
                if plan.hasTrial {
                    Text("3-day free trial")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(L.gold)
                } else if plan.id == SubscriptionManager.weeklyID {
                    Text("No free trial")
                        .font(.system(size: 9))
                        .foregroundStyle(L.inkSoft.opacity(0.6))
                } else {
                    Color.clear.frame(height: 13)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(isSelected ? L.green.opacity(0.15) : L.card, in: .rect(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(isSelected ? L.green : (isElevated ? L.green.opacity(0.4) : L.hairline), lineWidth: isSelected ? 2 : 1)
            )
            .scaleEffect(isElevated ? 1.04 : 1.0)
        }
        .buttonStyle(.plain)
    }

    private func featureRow(_ text: String, icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(L.green)
                .frame(width: 24)
            Text(text)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(L.ink)
            Spacer()
            Image(systemName: "checkmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(L.green)
        }
    }
}
