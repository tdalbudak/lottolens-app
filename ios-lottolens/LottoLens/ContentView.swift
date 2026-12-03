import SwiftUI

struct ContentView: View {
    @Environment(LottoStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @State private var tab: Tab = .scanner

    enum Tab { case scanner, tickets, picks, stats, settings }

    var body: some View {
        ZStack(alignment: .bottom) {
            L.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .scanner:  ScannerView()
                case .tickets:  MyTicketsView()
                case .picks:    SmartPicksView()
                case .stats:    StatsView()
                case .settings: NavigationStack { SettingsView() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Custom tab bar
            HStack(spacing: 0) {
                tabBtn(.scanner,  icon: "viewfinder",  label: ls("Scanner",    "Escáner"))
                tabBtn(.tickets,  icon: "ticket",       label: ls("Tickets",    "Boletos"))
                tabBtn(.picks,    icon: "sparkles",     label: ls("Picks",      "Picks"))
                tabBtn(.stats,    icon: "chart.bar",    label: ls("Stats",      "Stats"))
                tabBtn(.settings, icon: "gearshape",    label: ls("Settings",   "Ajustes"))
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
            .background(L.card.opacity(0.95))
            .overlay(Rectangle().frame(height: 1).foregroundStyle(L.hairline), alignment: .top)
        }
        .preferredColorScheme(settings.scheme.cs)
    }

    private func tabBtn(_ t: Tab, icon: String, label: String) -> some View {
        Button { withAnimation(.snappy) { tab = t } } label: {
            VStack(spacing: 4) {
                Image(systemName: tab == t ? "\(icon).fill" : icon)
                    .font(.system(size: 18))
                    .foregroundStyle(tab == t ? L.green : L.inkSoft)
                Text(label)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(tab == t ? L.green : L.inkSoft)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
