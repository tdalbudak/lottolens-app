import SwiftUI

struct ContentView: View {
    @Environment(LottoStore.self) private var store
    @State private var tab: Tab = .scanner

    enum Tab { case scanner, tickets, picks, stats }

    var body: some View {
        ZStack(alignment: .bottom) {
            L.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .scanner: ScannerView()
                case .tickets: MyTicketsView()
                case .picks:   SmartPicksView()
                case .stats:   StatsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Custom tab bar
            HStack(spacing: 0) {
                tabBtn(.scanner, icon: "viewfinder", label: "Scanner")
                tabBtn(.tickets, icon: "ticket", label: "My Tickets")
                tabBtn(.picks,   icon: "sparkles", label: "Smart Picks")
                tabBtn(.stats,   icon: "chart.bar", label: "Stats")
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
            .background(L.card.opacity(0.95))
            .overlay(Rectangle().frame(height: 1).foregroundStyle(L.hairline), alignment: .top)
        }
        .preferredColorScheme(.dark)
    }

    private func tabBtn(_ t: Tab, icon: String, label: String) -> some View {
        Button { withAnimation(.snappy) { tab = t } } label: {
            VStack(spacing: 4) {
                Image(systemName: tab == t ? "\(icon).fill" : icon)
                    .font(.system(size: 22))
                    .foregroundStyle(tab == t ? L.green : L.inkSoft)
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(tab == t ? L.green : L.inkSoft)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
