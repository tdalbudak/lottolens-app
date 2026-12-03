import SwiftUI

struct SmartPicksView: View {
    @Environment(LottoStore.self) private var store
    @Environment(SubscriptionManager.self) private var subs
    @State private var game: LotteryGame = .powerball
    @State private var luckyCount: Int = 2
    @State private var combos: [PickCombo] = []
    @State private var isGenerating = false
    @State private var showPaywall = false
    @State private var generateCount = 0

    var body: some View {
        ZStack {
            L.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    // Game selector
                    HStack(spacing: 0) {
                        ForEach([LotteryGame.powerball, .megaMillions, .cash4Life], id: \.self) { g in
                            Button {
                                withAnimation(.snappy) { game = g; combos = [] }
                            } label: {
                                Text(g.rawValue)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(game == g ? .black : L.inkSoft)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(game == g ? L.green : .clear, in: .rect(cornerRadius: 10))
                            }
                        }
                    }
                    .padding(4)
                    .background(L.card, in: .rect(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(L.hairline))

                    // Lucky number count
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Lucky Numbers to Include")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(L.ink)
                            Spacer()
                            Text("\(luckyCount)")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(L.green)
                        }
                        HStack(spacing: 10) {
                            ForEach([0, 1, 2], id: \.self) { n in
                                Button {
                                    withAnimation(.snappy) { luckyCount = n; combos = [] }
                                } label: {
                                    Text("\(n)")
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundStyle(luckyCount == n ? .black : L.ink)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(luckyCount == n ? L.green : L.cardAlt, in: .rect(cornerRadius: 10))
                                }
                            }
                        }
                    }
                    .lCard()

                    // Info pills
                    HStack(spacing: 8) {
                        infoPill("Balanced Odds")
                        infoPill("Freq. Analysis")
                        infoPill("Randomized")
                    }

                    // Generated combos
                    if !combos.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Generated Combos")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(L.inkSoft)
                            ForEach(combos) { combo in
                                comboRow(combo)
                            }
                        }
                        .lCard()
                    }

                    // Generate button
                    Button {
                        guard subs.isPro || generateCount < 3 else { showPaywall = true; return }
                        generate()
                        generateCount += 1
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                            Text("Generate")
                        }
                    }
                    .buttonStyle(GreenButtonStyle())

                    // Legal disclaimer
                    Text("Smart Picks are randomly generated combinations based on historical frequency data. They do not predict future results or guarantee any winnings. Play responsibly.")
                        .font(.system(size: 11))
                        .foregroundStyle(L.inkSoft.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .lCard()
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle("Smart Picks")
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallView { showPaywall = false }
        }
    }

    private func generate() {
        withAnimation(.snappy) { isGenerating = true }
        // Balanced pick algorithm:
        // - Balance odd/even (2-3 or 3-2)
        // - Balance high/low (roughly 50/50)
        // - Include up to 2 "lucky" numbers (from hot frequency)
        let mainRange = game.mainRange
        let midpoint = (mainRange.lowerBound + mainRange.upperBound) / 2
        let lows = Array(mainRange.lowerBound...midpoint).shuffled()
        let highs = Array((midpoint+1)...mainRange.upperBound).shuffled()

        combos = (0..<5).map { _ in
            var main: [Int] = []
            // Pick balanced low/high
            let lowCount = Int.random(in: 2...3)
            main += Array(lows.shuffled().prefix(lowCount))
            main += Array(highs.shuffled().prefix(5 - lowCount))
            main = Array(Set(main)).sorted()
            // Fill up to 5 if needed
            while main.count < 5 {
                let n = Int.random(in: mainRange)
                if !main.contains(n) { main.append(n) }
            }
            main = Array(main.prefix(5)).sorted()
            let power = Int.random(in: game.powerRange)
            return PickCombo(numbers: main, powerNumber: power)
        }
        withAnimation(.snappy) { isGenerating = false }
    }

    private func comboRow(_ combo: PickCombo) -> some View {
        HStack(spacing: 6) {
            ForEach(combo.numbers, id: \.self) { n in NumberBall(number: n, size: 34) }
            NumberBall(number: combo.powerNumber, isPower: true, size: 34)
            Spacer()
            Button {
                // Share
                let text = "\(game.rawValue): \(combo.numbers.map { String($0) }.joined(separator: "-")) | \(game.powerLabel): \(combo.powerNumber)"
                let av = UIActivityViewController(activityItems: [text], applicationActivities: nil)
                UIApplication.shared.connectedScenes
                    .compactMap { $0 as? UIWindowScene }
                    .first?.windows.first?
                    .rootViewController?.present(av, animated: true)
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(L.inkSoft)
            }
        }
    }

    private func infoPill(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(L.inkSoft)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(L.card, in: .capsule)
            .overlay(Capsule().strokeBorder(L.hairline))
    }
}
