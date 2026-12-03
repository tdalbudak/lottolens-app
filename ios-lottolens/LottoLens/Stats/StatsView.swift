import SwiftUI

struct StatsView: View {
    @State private var game: LotteryGame = .powerball
    @State private var hotNumbers: [(Int, Int)] = []  // (number, frequency)
    @State private var coldNumbers: [(Int, Int)] = []
    @State private var isLoading = false

    var body: some View {
        ZStack {
            L.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    // Game selector
                    HStack(spacing: 0) {
                        ForEach([LotteryGame.powerball, .megaMillions, .cash4Life], id: \.self) { g in
                            Button {
                                withAnimation(.snappy) { game = g }
                                Task { await loadStats() }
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

                    if isLoading {
                        ProgressView().tint(L.green).padding(40)
                    } else {
                        // Hot numbers
                        statsCard(title: "Hot Numbers",
                                  subtitle: "Most frequent in last 50 draws",
                                  numbers: hotNumbers,
                                  color: L.red)

                        // Cold numbers
                        statsCard(title: "Cold Numbers",
                                  subtitle: "Least frequent in last 50 draws",
                                  numbers: coldNumbers,
                                  color: Color(red: 0.3, green: 0.6, blue: 1.0))

                        // Legal disclaimer
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "info.circle.fill")
                                .foregroundStyle(L.inkSoft)
                                .font(.system(size: 16))
                            Text("For entertainment only. Past frequency does not predict future draws. Each draw is statistically independent. Play responsibly — lottery is a game of chance.")
                                .font(.system(size: 12))
                                .foregroundStyle(L.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .lCard()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle("Stats")
        .task { await loadStats() }
    }

    private func statsCard(title: String, subtitle: String, numbers: [(Int, Int)], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(L.ink)
                Text(subtitle).font(.system(size: 12)).foregroundStyle(L.inkSoft)
            }
            if numbers.isEmpty {
                Text("No data available")
                    .font(.system(size: 14))
                    .foregroundStyle(L.inkSoft)
            } else {
                // Grid of balls with frequency bar
                VStack(spacing: 10) {
                    ForEach(numbers.prefix(10), id: \.0) { num, freq in
                        HStack(spacing: 12) {
                            NumberBall(number: num, size: 36)
                            VStack(alignment: .leading, spacing: 3) {
                                GeometryReader { geo in
                                    let maxFreq = numbers.first?.1 ?? 1
                                    let pct = CGFloat(freq) / CGFloat(max(maxFreq, 1))
                                    ZStack(alignment: .leading) {
                                        Capsule().fill(color.opacity(0.15)).frame(height: 6)
                                        Capsule().fill(color).frame(width: geo.size.width * pct, height: 6)
                                    }
                                }
                                .frame(height: 6)
                                Text("\(freq)x").font(.system(size: 11)).foregroundStyle(L.inkSoft)
                            }
                        }
                    }
                }
            }
        }
        .lCard()
    }

    private func loadStats() async {
        isLoading = true
        defer { isLoading = false }
        guard let results = try? await DrawService.shared.fetchResults(for: game) else { return }
        var freq: [Int: Int] = [:]
        for result in results {
            for n in result.numbers { freq[n, default: 0] += 1 }
        }
        let sorted = freq.sorted { $0.value > $1.value }
        hotNumbers = Array(sorted.prefix(10)).map { ($0.key, $0.value) }
        coldNumbers = Array(sorted.suffix(10).reversed()).map { ($0.key, $0.value) }
    }
}
