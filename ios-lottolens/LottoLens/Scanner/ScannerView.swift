import SwiftUI
import AVFoundation
import Vision
import PhotosUI

struct ScannerView: View {
    @Environment(LottoStore.self) private var store
    @Environment(SubscriptionManager.self) private var subs

    @State private var showingManual    = false
    @State private var showingPaywall   = false
    @State private var matchResult: ScannedTicket?
    @State private var showMatch        = false
    @State private var showOCRFailed    = false
    @State private var isManualScanning = false   // manual button spinner
    @State private var flashOpacity: Double = 0   // green flash overlay
    @State private var photoPicker: PhotosPickerItem?
    @State private var cameraSession    = CameraSession()
    @State private var latestResults: [LotteryGame: DrawResult] = [:]

    private let haptic = UIImpactFeedbackGenerator(style: .medium)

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
                    // Auto-scan status pill
                    HStack(spacing: 5) {
                        Circle()
                            .fill(cameraSession.autoScanPaused ? L.inkSoft : L.green)
                            .frame(width: 7, height: 7)
                        Text(cameraSession.autoScanPaused ? "Paused" : "Scanning")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(cameraSession.autoScanPaused ? L.inkSoft : L.green)
                    }
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(L.card, in: .capsule)
                    .overlay(Capsule().strokeBorder(L.hairline))
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 12)

                // Camera view
                ZStack {
                    CameraPreviewView(session: cameraSession)
                        .clipShape(.rect(cornerRadius: 20))

                    // Green flash overlay (fires on successful auto-scan)
                    RoundedRectangle(cornerRadius: 20)
                        .fill(L.green.opacity(flashOpacity))
                        .allowsHitTesting(false)

                    // Alignment frame
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(
                            flashOpacity > 0 ? L.green : L.green.opacity(0.8),
                            lineWidth: flashOpacity > 0 ? 3 : 2
                        )
                        .padding(28)
                        .overlay(
                            Text(cameraSession.autoScanPaused ? "Ticket detected!" : "Align your ticket")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(L.green)
                                .padding(.horizontal, 12).padding(.vertical, 5)
                                .background(.black.opacity(0.5), in: .capsule)
                                .padding(.top, 36),
                            alignment: .top
                        )

                    // Bottom controls
                    VStack {
                        Spacer()
                        HStack(spacing: 16) {
                            // Torch
                            Button { cameraSession.toggleTorch() } label: {
                                Image(systemName: cameraSession.torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(cameraSession.torchOn ? L.gold : L.ink)
                                    .frame(width: 44, height: 44)
                                    .background(L.card.opacity(0.9), in: .circle)
                            }

                            // Manual shutter (fallback — uses .accurate OCR)
                            Button {
                                guard canScan else { showingPaywall = true; return }
                                triggerManualCapture()
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(isManualScanning ? L.green.opacity(0.5) : L.green)
                                        .frame(width: 72, height: 72)
                                    if isManualScanning {
                                        ProgressView().tint(.black).scaleEffect(1.2)
                                    } else {
                                        Image(systemName: "viewfinder")
                                            .font(.system(size: 28, weight: .semibold))
                                            .foregroundStyle(.black)
                                    }
                                }
                            }
                            .disabled(isManualScanning)

                            // Photo library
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

                // Free scan counter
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

                // Manual entry link
                Button("Enter manually") {
                    guard canScan else { showingPaywall = true; return }
                    showingManual = true
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(L.inkSoft)
                .padding(.top, 12)

                Spacer()

                // Latest draws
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
                .padding(.bottom, 100)
            }
        }
        .onAppear {
            haptic.prepare()
            cameraSession.autoScanPaused = false
            cameraSession.onTicketDetected = { [self] observations in
                handleDetectedTicket(observations: observations)
            }
            cameraSession.start()
            Task { await loadLatestResults() }
        }
        .onDisappear { cameraSession.stop() }
        .onChange(of: photoPicker) { _, item in
            Task {
                guard let item,
                      let data = try? await item.loadTransferable(type: Data.self),
                      let img  = UIImage(data: data) else { return }
                processImageManually(img)
            }
        }
        .onChange(of: showMatch) { _, visible in
            // Resume auto-scan when sheet is dismissed
            if !visible { cameraSession.autoScanPaused = false }
        }
        .sheet(isPresented: $showingManual) {
            ManualEntryView(game: .powerball) { ticket in
                var t = ticket
                if t.drawDate == nil { t.drawDate = nextDraw(for: ticket.game) }
                matchResult = ScannedTicket(ticket: t, result: nil)
                showMatch   = true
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
            Text("Couldn't read the numbers from this ticket. Try better lighting, hold steady, or enter them manually.")
        }
    }

    // MARK: - Helpers
    private var canScan: Bool { subs.isPro || store.freeScanLeft > 0 }

    // Called by auto-scan on main thread
    private func handleDetectedTicket(observations: [VNRecognizedTextObservation]) {
        guard !showMatch else { return }   // already showing result
        guard canScan else { showingPaywall = true; return }
        guard let parsed = TicketParser.parse(observations: observations) else { return }

        // Deduct credit — numbers are about to appear on screen
        store.useScanCredit()

        // Pause auto-scan immediately
        cameraSession.autoScanPaused = true

        // Green flash
        withAnimation(.easeIn(duration: 0.08))  { flashOpacity = 0.45 }
        withAnimation(.easeOut(duration: 0.35).delay(0.08)) { flashOpacity = 0 }

        // Haptic
        haptic.impactOccurred()

        // Show result
        let ticket = LotteryTicket(
            game: parsed.game,
            lines: parsed.lines,
            drawDate: parsed.drawDate ?? nextDraw(for: parsed.game)
        )
        matchResult = ScannedTicket(ticket: ticket, result: nil)

        // Small delay so flash is visible before sheet appears
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            showMatch = true
        }
    }

    // Manual shutter — uses .accurate OCR for best quality
    private func triggerManualCapture() {
        isManualScanning = true
        cameraSession.capturePhoto { image in
            guard let image else {
                Task { @MainActor in isManualScanning = false }
                return
            }
            processImageManually(image)
        }
    }

    private func processImageManually(_ image: UIImage) {
        guard canScan else { showingPaywall = true; return }
        guard let cgImage = image.cgImage else {
            isManualScanning = false
            return
        }
        isManualScanning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let request = VNRecognizeTextRequest { req, _ in
                let observations = req.results as? [VNRecognizedTextObservation] ?? []
                let parsed = TicketParser.parse(observations: observations)
                Task { @MainActor in
                    isManualScanning = false
                    guard let parsed, !parsed.lines.isEmpty else {
                        showOCRFailed = true
                        return  // OCR failed — no credit deducted
                    }
                    // Deduct credit only here, when numbers successfully appear
                    store.useScanCredit()
                    let ticket = LotteryTicket(
                        game: parsed.game,
                        lines: parsed.lines,
                        drawDate: parsed.drawDate ?? nextDraw(for: parsed.game)
                    )
                    matchResult = ScannedTicket(ticket: ticket, result: nil)
                    showMatch   = true
                }
            }
            request.recognitionLevel       = .accurate
            request.usesLanguageCorrection = false
            request.recognitionLanguages   = ["en-US"]
            try? VNImageRequestHandler(cgImage: cgImage, orientation: .up).perform([request])
        }
    }

    private func loadLatestResults() async {
        for game in LotteryGame.allCases {
            if let result = await DrawService.shared.latestResult(for: game) {
                latestResults[game] = result
            }
        }
    }

    private func nextDraw(for game: LotteryGame) -> Date {
        var cal = Calendar.current
        cal.timeZone = TimeZone(identifier: "America/New_York")!
        let now = Date()
        let drawDays: Set<Int>
        switch game {
        case .powerball:    drawDays = [2, 4, 7]
        case .megaMillions: drawDays = [3, 6]
        case .cash4Life:    drawDays = [1, 2, 3, 4, 5, 6, 7]
        }
        for offset in 1...7 {
            let candidate = cal.date(byAdding: .day, value: offset, to: now)!
            if drawDays.contains(cal.component(.weekday, from: candidate)) {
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
                    ForEach(r.numbers, id: \.self) { n in NumberBall(number: n, size: 26) }
                    NumberBall(number: r.powerNumber, isPower: true, size: 26)
                }
                Spacer()
                Text(r.drawDate, style: .date).font(.system(size: 11)).foregroundStyle(L.inkSoft)
            } else {
                Text("Loading...").font(.system(size: 13)).foregroundStyle(L.inkSoft)
                Spacer()
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(L.card, in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(L.hairline))
    }
}

// MARK: - Scanned Ticket helper
struct ScannedTicket {
    var ticket: LotteryTicket
    var result: DrawResult?
}
