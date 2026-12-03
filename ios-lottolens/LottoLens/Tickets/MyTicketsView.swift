import SwiftUI

struct MyTicketsView: View {
    @Environment(LottoStore.self) private var store
    @State private var showJackpotSetup = false

    var body: some View {
        ZStack {
            L.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    // Total won card
                    VStack(spacing: 4) {
                        Text("Total Prize Won")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(L.inkSoft)
                        Text(store.totalWon > 0 ? "$\(store.totalWon.formatted())" : "$0")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(store.totalWon > 0 ? L.gold : L.inkSoft)
                        Text("Last 12 months")
                            .font(.system(size: 12))
                            .foregroundStyle(L.inkSoft.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity)
                    .lCard(padding: 24)

                    // Jackpot alarm
                    jackpotAlarmCard

                    // Pending tickets
                    if !store.pendingTickets.isEmpty {
                        sectionHeader("Pending Draw")
                        ForEach(store.pendingTickets) { ticket in
                            ticketRow(ticket, isPending: true)
                        }
                    }

                    // Past tickets
                    if !store.pastTickets.isEmpty {
                        sectionHeader("Past Tickets")
                        ForEach(store.pastTickets) { ticket in
                            ticketRow(ticket, isPending: false)
                        }
                    }

                    if store.tickets.isEmpty {
                        emptyState
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle("My Tickets")
        .sheet(isPresented: $showJackpotSetup) {
            JackpotAlarmSheet()
        }
        .onAppear {
            Task { await store.checkPendingTickets() }
        }
    }

    private var jackpotAlarmCard: some View {
        @Bindable var store = store
        return HStack(spacing: 14) {
            Image(systemName: "alarm.fill")
                .foregroundStyle(L.gold)
                .font(.system(size: 22))
            VStack(alignment: .leading, spacing: 2) {
                Text("Jackpot Alarm")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(L.ink)
                Text("Alert me at $\(store.jackpotThreshold)M+")
                    .font(.system(size: 12))
                    .foregroundStyle(L.inkSoft)
            }
            Spacer()
            Toggle("", isOn: Binding(
                get: { store.jackpotThreshold > 0 },
                set: { _ in showJackpotSetup = true }
            ))
            .tint(L.green)
        }
        .lCard()
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(L.inkSoft)
            Spacer()
        }
    }

    private func ticketRow(_ ticket: LotteryTicket, isPending: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(ticket.game.rawValue)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(L.ink)
                Spacer()
                if isPending {
                    Label("Pending", systemImage: "clock")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(L.gold)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(L.gold.opacity(0.15), in: .capsule)
                } else if ticket.status == .won, let prize = ticket.matchResult?.prizeLabel {
                    Text("Won \(prize)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(L.green, in: .capsule)
                } else {
                    Text("No Win")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(L.inkSoft)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(L.hairline, in: .capsule)
                }
            }

            // Show first line of numbers
            if let firstLine = ticket.lines.first {
                HStack(spacing: 6) {
                    ForEach(firstLine.prefix(5), id: \.self) { n in NumberBall(number: n, size: 28) }
                    if firstLine.count >= 6 { NumberBall(number: firstLine[5], isPower: true, size: 28) }
                    if ticket.lines.count > 1 {
                        Text("+\(ticket.lines.count - 1) more")
                            .font(.system(size: 11)).foregroundStyle(L.inkSoft)
                    }
                    Spacer()
                }
            }

            if isPending, let drawDate = ticket.drawDate {
                HStack(spacing: 6) {
                    Image(systemName: "timer").font(.system(size: 11)).foregroundStyle(L.green)
                    Text("Draw in ")
                        .font(.system(size: 12))
                        .foregroundStyle(L.inkSoft)
                    Text(drawDate, style: .relative)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(L.green)
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "calendar").font(.system(size: 11)).foregroundStyle(L.inkSoft)
                    Text(ticket.savedDate, style: .date)
                        .font(.system(size: 12))
                        .foregroundStyle(L.inkSoft)
                }
            }
        }
        .lCard()
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) { store.deleteTicket(id: ticket.id) } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "ticket").font(.system(size: 48)).foregroundStyle(L.green.opacity(0.5))
            Text("No tickets yet").font(.system(size: 20, weight: .bold)).foregroundStyle(L.ink)
            Text("Scan a ticket from the Scanner tab to get started.")
                .font(.system(size: 15)).foregroundStyle(L.inkSoft).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }
}

// MARK: - Jackpot Alarm Sheet
struct JackpotAlarmSheet: View {
    @Environment(LottoStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var threshold: Double = 500

    var body: some View {
        NavigationStack {
            ZStack {
                L.bg.ignoresSafeArea()
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Text("$\(Int(threshold))M+")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(L.gold)
                        Text("Notify me when jackpot exceeds this amount")
                            .font(.system(size: 15))
                            .foregroundStyle(L.inkSoft)
                            .multilineTextAlignment(.center)
                    }

                    Slider(value: $threshold, in: 100...2000, step: 50)
                        .tint(L.green)
                        .padding(.horizontal)

                    HStack {
                        Text("$100M").foregroundStyle(L.inkSoft)
                        Spacer()
                        Text("$2B").foregroundStyle(L.inkSoft)
                    }
                    .font(.system(size: 12))
                    .padding(.horizontal)

                    Text("Lotto Scan doesn't have access to live jackpot data. This alert fires daily on draw days as a reminder — you'll need to verify the actual jackpot amount.")
                        .font(.system(size: 12))
                        .foregroundStyle(L.inkSoft)
                        .multilineTextAlignment(.center)
                        .lCard()
                }
                .padding(20)
            }
            .navigationTitle("Jackpot Alarm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.foregroundStyle(L.inkSoft)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.jackpotThreshold = Int(threshold)
                        for game in [LotteryGame.powerball, .megaMillions] {
                            NotificationManager.shared.scheduleJackpotAlert(game: game, threshold: Int(threshold))
                        }
                        dismiss()
                    }
                    .fontWeight(.bold).foregroundStyle(L.green)
                }
            }
        }
        .onAppear { threshold = Double(store.jackpotThreshold) }
    }
}
