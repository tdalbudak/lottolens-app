import AVFoundation
import UIKit
import SwiftUI
import Vision

// MARK: - Ticket Parser

struct TicketParser {

    struct ParsedTicket {
        var game: LotteryGame
        var lines: [[Int]]
        var drawDate: Date?
    }

    // Entry point for both continuous (observations) and manual (image) paths
    static func parse(observations: [VNRecognizedTextObservation], game: LotteryGame? = nil) -> ParsedTicket? {
        let strings = observations.compactMap { $0.topCandidates(1).first?.string }
        let detectedGame = game ?? detectGame(in: strings)
        let drawDate     = detectDate(in: strings)

        // 1. Try per-observation parsing first (handles single-observation full rows)
        var lines = extractLinesFromStrings(strings, game: detectedGame)

        // 2. If we got less than expected, try Y-clustering (handles split observations)
        if lines.isEmpty {
            lines = extractLinesFromClusters(observations, game: detectedGame)
        }

        guard !lines.isEmpty else { return nil }
        return ParsedTicket(game: detectedGame, lines: lines, drawDate: drawDate)
    }

    // MARK: Game Detection
    static func detectGame(in strings: [String]) -> LotteryGame {
        let combined = strings.joined(separator: " ").uppercased()
        if combined.contains("MEGA")       { return .megaMillions }
        if combined.contains("CASH4LIFE") || combined.contains("CASH 4") { return .cash4Life }
        if combined.contains("LUCKY")      { return .luckyForLife }
        return .powerball
    }

    // MARK: Date Detection  ("Mon Sep 01 2025", "Sep 01 2025")
    static func detectDate(in strings: [String]) -> Date? {
        let combined = strings.joined(separator: " ")
        let formats = ["EEE MMM dd yyyy", "MMM dd yyyy", "EEE MMM d yyyy", "MMM d yyyy"]
        for fmt in formats {
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US")
            df.dateFormat = fmt
            // Scan sliding 3-4 word windows
            let words = combined.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
            for len in [4, 3] {
                guard words.count >= len else { continue }
                for i in 0...(words.count - len) {
                    let candidate = words[i..<(i + len)].joined(separator: " ")
                    if let d = df.date(from: candidate) { return d }
                }
            }
        }
        return nil
    }

    // MARK: - Strategy 1: Parse each OCR string directly
    private static func extractLinesFromStrings(_ strings: [String], game: LotteryGame) -> [[Int]] {
        var lines: [[Int]] = []
        for s in strings {
            if let line = parseLine(s, game: game) {
                lines.append(line)
            }
        }
        return lines
    }

    // MARK: - Strategy 2: Y-cluster observations then merge numbers per row
    private static func extractLinesFromClusters(_ observations: [VNRecognizedTextObservation],
                                                  game: LotteryGame) -> [[Int]] {
        guard !observations.isEmpty else { return [] }

        // Sort by Y descending (top of ticket first; Vision origin is bottom-left)
        let sorted = observations.sorted { $0.boundingBox.midY > $1.boundingBox.midY }

        // Cluster observations within 4% Y tolerance
        var clusters: [[(text: String, x: CGFloat)]] = []
        var used = Set<Int>()

        for (i, obs) in sorted.enumerated() {
            guard !used.contains(i),
                  let text = obs.topCandidates(1).first?.string else { continue }
            var cluster = [(text: text, x: obs.boundingBox.minX)]
            used.insert(i)
            let refY = obs.boundingBox.midY
            for (j, other) in sorted.enumerated() {
                guard !used.contains(j),
                      let oText = other.topCandidates(1).first?.string else { continue }
                if abs(other.boundingBox.midY - refY) < 0.04 {
                    cluster.append((text: oText, x: other.boundingBox.minX))
                    used.insert(j)
                }
            }
            cluster.sort { $0.x < $1.x }
            clusters.append(cluster)
        }

        // For each cluster, merge text left-to-right and try to extract a line
        var lines: [[Int]] = []
        for cluster in clusters {
            let merged = cluster.map { $0.text }.joined(separator: " ")
            if let line = parseLine(merged, game: game) {
                lines.append(line)
            }
        }
        return lines
    }

    // MARK: - Core Line Parser
    // Handles: "A.16 21 34 56 64   17", "B.01 04 21 27 62 23", plain "16 21 34 56 64 17"
    static func parseLine(_ raw: String, game: LotteryGame) -> [Int]? {
        var text = raw

        // Strip letter prefix: "A.", "B.", "C.", "D.", "E." (with optional space)
        // Also handles "A16" (prefix glued to number by OCR)
        text = text.replacingOccurrences(
            of: #"(?i)^[A-E]\s*[\.\:]\s*"#, with: "", options: .regularExpression)
        text = text.replacingOccurrences(
            of: #"(?i)^[A-E](?=\d)"#,       with: "", options: .regularExpression)

        // Extract all integer tokens, ignoring surrounding punctuation/letters
        let tokens = text.components(separatedBy: CharacterSet.whitespaces
            .union(.init(charactersIn: ",-./|")))
        let nums = tokens.compactMap { token -> Int? in
            // Strip any leading/trailing letters (e.g. "17." or "O1" OCR misread)
            let clean = token.trimmingCharacters(in: .letters.union(.punctuationCharacters))
            return Int(clean)
        }.filter { $0 >= 1 && $0 <= 99 }

        guard nums.count >= 6 else { return nil }

        let main  = Array(nums.prefix(5))
        let bonus = nums[5]

        // Validate ranges per game
        switch game {
        case .powerball:
            guard main.allSatisfy({ (1...69).contains($0) }),
                  (1...26).contains(bonus) else { return nil }
        case .megaMillions:
            guard main.allSatisfy({ (1...70).contains($0) }),
                  (1...25).contains(bonus) else { return nil }
        default:
            guard main.allSatisfy({ (1...60).contains($0) }),
                  (1...4).contains(bonus) || (1...18).contains(bonus) else { return nil }
        }

        return Array(nums.prefix(6))
    }

    // Quick heuristic: does this string look like a ticket row?
    static func looksLikeTicketRow(_ text: String) -> Bool {
        let stripped = text.replacingOccurrences(
            of: #"(?i)^[A-E]\s*[\.\:]?\s*"#, with: "", options: .regularExpression)
        let nums = stripped
            .components(separatedBy: .whitespaces)
            .compactMap { Int($0.trimmingCharacters(in: .letters.union(.punctuationCharacters))) }
            .filter { $0 >= 1 && $0 <= 99 }
        return nums.count >= 5
    }
}

// MARK: - Camera Session (Real-Time Video + Photo Fallback)

@Observable
class CameraSession: NSObject {
    var torchOn        = false
    var autoScanPaused = false   // set true after a hit, resumed when sheet dismissed

    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let ocrQueue    = DispatchQueue(label: "com.lottoscan.ocr", qos: .userInitiated)

    private var photoCompletion: ((UIImage?) -> Void)?
    private var lastScanTime: Date = .distantPast
    private var isScanningFrame = false
    private let scanInterval: TimeInterval = 0.4

    // Called on main thread when a valid ticket is detected
    var onTicketDetected: (([VNRecognizedTextObservation]) -> Void)?

    func start() {
        guard !session.isRunning else { return }
        session.sessionPreset = .hd1280x720   // good balance for OCR

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input  = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }
        session.addInput(input)

        // Video output — continuous OCR frames
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: ocrQueue)
        if session.canAddOutput(videoOutput) { session.addOutput(videoOutput) }

        // Photo output — manual capture fallback
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }

        DispatchQueue.global(qos: .userInitiated).async { self.session.startRunning() }
    }

    func stop() {
        session.stopRunning()
    }

    func toggleTorch() {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        try? device.lockForConfiguration()
        torchOn.toggle()
        device.torchMode = torchOn ? .on : .off
        device.unlockForConfiguration()
    }

    func capturePhoto(completion: @escaping (UIImage?) -> Void) {
        photoCompletion = completion
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }
}

// MARK: Video Frame Delegate
extension CameraSession: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard !autoScanPaused,
              !isScanningFrame,
              Date().timeIntervalSince(lastScanTime) >= scanInterval,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        isScanningFrame = true
        lastScanTime    = Date()

        let request = VNRecognizeTextRequest { [weak self] req, _ in
            defer { self?.isScanningFrame = false }
            guard let observations = req.results as? [VNRecognizedTextObservation],
                  !observations.isEmpty else { return }

            // Quick filter: does any observation look like a ticket row?
            let hasTicketRow = observations.contains {
                guard let t = $0.topCandidates(1).first?.string else { return false }
                return TicketParser.looksLikeTicketRow(t)
            }
            guard hasTicketRow else { return }

            // Full parse check
            guard TicketParser.parse(observations: observations) != nil else { return }

            DispatchQueue.main.async { [weak self] in
                self?.onTicketDetected?(observations)
            }
        }
        request.recognitionLevel       = .fast      // fast = real-time capable
        request.usesLanguageCorrection = false       // critical for numbers
        request.recognitionLanguages   = ["en-US"]
        // Focus OCR on centre 90×80% of frame (the alignment box area)
        request.regionOfInterest       = CGRect(x: 0.05, y: 0.1, width: 0.90, height: 0.80)

        // iPhone back camera video in portrait → orientation is .right
        try? VNImageRequestHandler(cvPixelBuffer: pixelBuffer,
                                   orientation: .right).perform([request])
    }
}

// MARK: Photo Capture Delegate (manual fallback)
extension CameraSession: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let data = photo.fileDataRepresentation() else { photoCompletion?(nil); return }
        photoCompletion?(UIImage(data: data))
        photoCompletion = nil
    }
}

// MARK: - Camera Preview
struct CameraPreviewView: UIViewRepresentable {
    let session: CameraSession

    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        v.previewLayer.session      = session.session
        v.previewLayer.videoGravity = .resizeAspectFill
        return v
    }
    func updateUIView(_ uiView: PreviewView, context: Context) {}

    class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

// MARK: - Manual Entry
struct ManualEntryView: View {
    let game: LotteryGame
    var onSave: (LotteryTicket) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var lines: [[String]] = [Array(repeating: "", count: 6)]

    var body: some View {
        NavigationStack {
            ZStack {
                L.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        Text("Enter your \(game.rawValue) numbers")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(L.ink)
                            .padding(.top, 8)

                        ForEach(lines.indices, id: \.self) { lineIdx in
                            lineRow(lineIdx)
                        }

                        if lines.count < 5 {
                            Button("+ Add another line") { lines.append(Array(repeating: "", count: 6)) }
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(L.green)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.foregroundStyle(L.inkSoft)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveTicket() }
                        .fontWeight(.bold).foregroundStyle(L.green)
                }
            }
        }
    }

    private func lineRow(_ idx: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Line \(idx + 1)")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(L.inkSoft)
            HStack(spacing: 8) {
                ForEach(0..<5, id: \.self) { numIdx in
                    numberField(lineIdx: idx, numIdx: numIdx, isPower: false)
                }
                numberField(lineIdx: idx, numIdx: 5, isPower: true)
            }
        }
        .lCard()
    }

    private func numberField(lineIdx: Int, numIdx: Int, isPower: Bool) -> some View {
        TextField(isPower ? String(game.powerLabel.prefix(2)) : "\(numIdx+1)", text: Binding(
            get: { lines[lineIdx][numIdx] },
            set: { lines[lineIdx][numIdx] = $0 }
        ))
        .keyboardType(.numberPad)
        .font(.system(size: 17, weight: .bold, design: .rounded))
        .foregroundStyle(isPower ? L.red : L.ink)
        .multilineTextAlignment(.center)
        .frame(height: 44)
        .background(isPower ? L.red.opacity(0.15) : L.cardAlt, in: .circle)
        .overlay(Circle().strokeBorder(isPower ? L.red.opacity(0.5) : L.hairline))
        .frame(maxWidth: .infinity)
    }

    private func saveTicket() {
        let parsed = lines.compactMap { row -> [Int]? in
            let nums = row.compactMap { Int($0) }
            return nums.count == 6 ? nums : nil
        }
        guard !parsed.isEmpty else { return }
        let ticket = LotteryTicket(game: game, lines: parsed, drawDate: nil)
        onSave(ticket)
        dismiss()
    }
}

// MARK: - Match Card
struct MatchCardView: View {
    let scannedTicket: ScannedTicket
    var onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    private var ticket: LotteryTicket { scannedTicket.ticket }

    var body: some View {
        NavigationStack {
            ZStack {
                L.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 24) {
                        VStack(spacing: 12) {
                            ZStack {
                                Circle().fill(L.gold.opacity(0.15)).frame(width: 100, height: 100)
                                Image(systemName: "trophy.fill")
                                    .font(.system(size: 48))
                                    .foregroundStyle(L.gold)
                            }
                            Text("Ticket Scanned!")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(L.ink)
                            Text("Save it to track the draw result automatically.")
                                .font(.system(size: 15))
                                .foregroundStyle(L.inkSoft)
                                .multilineTextAlignment(.center)
                        }

                        VStack(spacing: 12) {
                            HStack {
                                Text(ticket.game.rawValue)
                                    .font(.system(size: 17, weight: .bold)).foregroundStyle(L.ink)
                                Spacer()
                                Text("\(ticket.lines.count) line\(ticket.lines.count == 1 ? "" : "s")")
                                    .font(.system(size: 13)).foregroundStyle(L.inkSoft)
                            }
                            ForEach(ticket.lines.indices, id: \.self) { i in
                                let line = ticket.lines[i]
                                HStack(spacing: 6) {
                                    ForEach(line.prefix(5), id: \.self) { n in NumberBall(number: n, size: 32) }
                                    if line.count >= 6 { NumberBall(number: line[5], isPower: true, size: 32) }
                                    Spacer()
                                }
                            }
                        }
                        .lCard()

                        if let drawDate = ticket.drawDate {
                            HStack {
                                Image(systemName: "calendar.badge.clock").foregroundStyle(L.green)
                                Text("Draw: ").foregroundStyle(L.inkSoft)
                                Text(drawDate, style: .date).foregroundStyle(L.ink)
                                Spacer()
                                Text(drawDate, style: .time).font(.system(size: 13)).foregroundStyle(L.inkSoft)
                            }
                            .font(.system(size: 14))
                            .lCard()
                        }

                        Button("Save to My Tickets", action: onSave)
                            .buttonStyle(GreenButtonStyle())
                    }
                    .padding(20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Discard") { dismiss() }.foregroundStyle(L.inkSoft)
                }
            }
        }
    }
}
