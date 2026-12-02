import AVFoundation
import UIKit
import SwiftUI

// MARK: - Camera Session
@Observable
class CameraSession: NSObject {
    var torchOn = false
    let session = AVCaptureSession()
    private var photoOutput = AVCapturePhotoOutput()
    private var photoCompletion: ((UIImage?) -> Void)?

    func start() {
        guard !session.isRunning else { return }
        session.sessionPreset = .photo
        guard let device = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }
        session.addInput(input)
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
        DispatchQueue.global(qos: .background).async { self.session.startRunning() }
    }

    func stop() { session.stopRunning() }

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

extension CameraSession: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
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
        v.previewLayer.session = session.session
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
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(L.inkSoft)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveTicket() }
                        .fontWeight(.bold)
                        .foregroundStyle(L.green)
                }
            }
        }
        .preferredColorScheme(.dark)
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
        .background(isPower ? L.red.opacity(0.15) : Color(white: 0.15), in: .circle)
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
                        // Trophy / result header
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

                        // Lines preview
                        VStack(spacing: 12) {
                            HStack {
                                Text(ticket.game.rawValue)
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(L.ink)
                                Spacer()
                                Text("\(ticket.lines.count) line\(ticket.lines.count == 1 ? "" : "s")")
                                    .font(.system(size: 13))
                                    .foregroundStyle(L.inkSoft)
                            }
                            ForEach(ticket.lines.indices, id: \.self) { i in
                                let line = ticket.lines[i]
                                HStack(spacing: 6) {
                                    ForEach(line.prefix(5), id: \.self) { n in
                                        NumberBall(number: n, size: 32)
                                    }
                                    if line.count >= 6 {
                                        NumberBall(number: line[5], isPower: true, size: 32)
                                    }
                                    Spacer()
                                }
                            }
                        }
                        .lCard()

                        if let drawDate = ticket.drawDate {
                            HStack {
                                Image(systemName: "calendar.badge.clock").foregroundStyle(L.green)
                                Text("Next draw: ")
                                    .foregroundStyle(L.inkSoft)
                                Text(drawDate, style: .date)
                                    .foregroundStyle(L.ink)
                                Spacer()
                                Image(systemName: "clock").foregroundStyle(L.inkSoft)
                                Text(drawDate, style: .time)
                                    .foregroundStyle(L.inkSoft)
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
        .preferredColorScheme(.dark)
    }
}
