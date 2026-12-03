import SwiftUI
import AVFoundation
import Vision
import PhotosUI

struct ScannerView: View {
    @Environment(LottoStore.self) private var store
    @Environment(SubscriptionManager.self) private var subs

    @State private var selectedGame: LotteryGame = .powerball
    @State private var showingManual = false
    @State private var showingPaywall = false
    @State private var matchResult: ScannedTicket?
    @State private var showMatch = false
    @State private var showOCRFailed = false
    @State private var isOCRProcessing = false
    @State private var photoPicker: PhotosPickerItem?
    @State private var cameraSession = CameraSession()

    // Latest draw results for display
    @State private var latestResults: [LotteryGame: DrawResult] = [:]

    var body: some View {
        ZStack {
            L.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Image(systemName: "viewfinder")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(L.green)
                    Text("Lotto Scan")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(L.ink)
                    Spacer()
                    // Jackpot display
                    if let _ = latestResults[selectedGame] {
                        HStack(spacing: 4) {
                            Image(systemName: "trophy.fill").foregroundStyle(L.gold).font(.system(size: 12))
                            Text("Jackpot").font(.system(size: 12)).foregroundStyle(L.inkSoft)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(L.card, in: .capsule)
                        .overlay(Capsule().strokeBorder(L.hairline))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 12)

                // Camera view area
                ZStack {
                    CameraPreviewView(session: cameraSession)
                        .clipShape(.rect(cornerRadius: 20))
                        .overlay(
                            // Alignment frame
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(L.green, lineWidth: 2)
                                .padding(28)
                                .overlay(
                                    Text("Align your ticket")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(L.green)
                                        .padding(.horizontal, 12).padding(.vertical, 5)
                                        .background(.black.opacity(0.5), in: .capsule)
                                        .padding(.top, 36),
                                    alignment: .top
                                )
                        )

                    // Flash + Photo buttons
                    VStack {
                        Spacer()
                        HStack(spacing: 16) {
                            // Torch
                            Button {
                                cameraSession.toggleTorch()
                            } label: {
                                Image(systemName: cameraSession.torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(cameraSession.torchOn ? L.gold : L.ink)
                                    .frame(width: 44, height: 44)
                                    .background(L.card.opacity(0.9), in: .circle)
                            }

                            // Scan button
                            Button {
                                guard canScan else { showingPaywall = true; return }
                                cameraSession.capturePhoto { image in
                                    guard let image else { return }
                                    processImage(image)
                                }
                            } label: {
                                ZStack {
                                    Circle().fill(isOCRProcessing ? L.green.opacity(0.5) : L.green)
                                        .frame(width: 72, height: 72)
                                    if isOCRProcessing {
                                        ProgressView().tint(.black).scaleEffect(1.2)
                                    } else {
                                        Image(systemName: "viewfinder")
                                            .font(.system(size: 28, weight: .semibold))
                                            .foregroundStyle(.black)
                                    }
                                }
                            }
                            .disabled(isOCRProcessing)

                            // Photo import
                            PhotosPicker(selection: $photoPicker, matching: .images) {
                                Image(systemName: "photo.on.rectangle")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(L.ink)
                                    .frame(width: 44, height: 44)
                                    .background(L.card.opacity(0.9), in: .circle)
                            }
                        }
                        .padding(.bottom, 20)
                    }
                }
                .frame(height: 340)
                .padding(.horizontal, 16)

                // Free scan counter (non-pro)
                if !subs.isPro {
                    HStack(spacing: 6) {
                        Image(systemName: "viewfinder.circle")
                            .foregroundStyle(store.freeScanLeft > 0 ? L.green : L.inkSoft)
                        Text(store.freeScanLeft > 0
                             ? "\(store.freeScanLeft) free scan\(store.freeScanLeft == 1 ? "" : "s") remaining"
                             : "Free scans used — upgrade for unlimited")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(store.freeScanLeft > 0 ? L.green : L.inkSoft)
                    }
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(L.card, in: .rect(cornerRadius: 12))
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                }

                // Manual entry
                Button("Enter manually") {
                    guard canScan else { showingPaywall = true; return }
                    showingManual = true
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(L.inkSoft)
                .padding(.top, 12)

                Spacer()

                // Latest draws list
                VStack(alignment: .leading, spacing: 10) {
                    Text("Latest Results")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(L.inkSoft)
                        .padding(.leading, 4)
                    ForEach(LotteryGame.allCases.prefix(3)) { game in
                        latestDrawRow(game)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 100) // tab bar space
            }
        }
        .onAppear {
            cameraSession.start()
            Task { await loadLatestResults() }
        }
        .onDisappear { cameraSession.stop() }
        .onChange(of: photoPicker) { _, item in
            Task {
                guard let item,
                      let data = try? await item.loadTransferable(type: Data.self),
                      let uiImage = UIImage(data: data) else { return }
                processImage(uiImage)
            }
        }
        .sheet(isPresented: $showingManual) {
            ManualEntryView(game: selectedGame) { ticket in
                let scanned = ScannedTicket(ticket: ticket, result: nil)
                matchResult = scanned
                showMatch = true
            }
        }
        .sheet(isPresented: $showMatch) {
            if let m = matchResult {
                MatchCardView(scannedTicket: m) {
                    store.addTicket(m.ticket)
                    showMatch = false
                }
            }
        }
        .fullScreenCover(isPresented: $showingPaywall) {
            PaywallView { showingPaywall = false }
        }
        .alert("Ticket Not Recognized", isPresented: $showOCRFailed) {
            Button("Try Again") {}
            Button("Enter Manually") { showingManual = true }
        } message: {
            Text("Couldn't read the numbers from this ticket. Try better lighting or enter them manually.")
        }
    }

    private var canScan: Bool { subs.isPro || store.freeScanLeft > 0 }

    private func loadLatestResults() async {
        for game in LotteryGame.allCases {
            if let result = await DrawService.shared.latestResult(for: game) {
                latestResults[game] = result
            }
        }
    }

    private func processImage(_ image: UIImage) {
        guard let cgImage = image.cgImage else { return }
        isOCRProcessing = true
        DispatchQueue.global(qos: .userInitiated).async {
            let request = VNRecognizeTextRequest { req, _ in
                let strings = (req.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string } ?? []
                let (game, lines) = parseTicketText(strings)
                Task { @MainActor in
                    isOCRProcessing = false
                    if lines.isEmpty {
                        showOCRFailed = true
                    } else {
                        let ticket = LotteryTicket(game: game, lines: lines, drawDate: nextDraw(for: game))
                        matchResult = ScannedTicket(ticket: ticket, result: nil)
                        showMatch = true
                    }
                }
            }
            request.recognitionLevel = .accurate
            try? VNImageRequestHandler(cgImage: cgImage).perform([request])
        }
    }

    private func parseTicketText(_ lines: [String]) -> (LotteryGame, [[Int]]) {
        // Detect game
        let combined = lines.joined(separator: " ").lowercased()
        let game: LotteryGame
        if combined.contains("mega") { game = .megaMillions }
        else if combined.contains("cash4life") { game = .cash4Life }
        else if combined.contains("lucky") { game = .luckyForLife }
        else { game = .powerball }

        // Extract number rows (5+1 pattern)
        var result: [[Int]] = []
        for line in lines {
            let nums = line.components(separatedBy: CharacterSet.whitespaces.union(.init(charactersIn: "-,")))
                .compactMap { Int($0) }
                .filter { $0 >= 1 && $0 <= 99 }
            if nums.count >= 6 {
                result.append(Array(nums.prefix(6)))
            }
        }
        return (game, result)
    }

    private func nextDraw(for game: LotteryGame) -> Date {
        // Returns next draw date (approximate)
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "America/New_York")!
        let now = Date()
        let drawDays: Set<Int> // weekday: 1=Sun
        switch game {
        case .powerball:    drawDays = [2, 4, 7] // Mon Wed Sat
        case .megaMillions: drawDays = [3, 6]    // Tue Fri
        default:            drawDays = [2,3,4,5,6,7,1] // daily
        }
        for offset in 1...7 {
            let candidate = cal.date(byAdding: .day, value: offset, to: now)!
            let weekday = cal.component(.weekday, from: candidate)
            if drawDays.contains(weekday) {
                // Set to 10:59 PM ET
                return cal.date(bySettingHour: 22, minute: 59, second: 0, of: candidate) ?? candidate
            }
        }
        return cal.date(byAdding: .day, value: 3, to: now)!
    }

    private func latestDrawRow(_ game: LotteryGame) -> some View {
        HStack(spacing: 10) {
            Text(game.rawValue)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(L.ink)
                .frame(width: 110, alignment: .leading)
            if let r = latestResults[game] {
                HStack(spacing: 4) {
                    ForEach(r.numbers, id: \.self) { n in
                        NumberBall(number: n, size: 26)
                    }
                    NumberBall(number: r.powerNumber, isPower: true, size: 26)
                }
                Spacer()
                Text(r.drawDate, style: .date)
                    .font(.system(size: 11))
                    .foregroundStyle(L.inkSoft)
            } else {
                Text("Loading...")
                    .font(.system(size: 13))
                    .foregroundStyle(L.inkSoft)
                Spacer()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(L.card, in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(L.hairline))
    }
}

// MARK: - Scanned Ticket helper
struct ScannedTicket {
    var ticket: LotteryTicket
    var result: DrawResult?
}
