import SwiftUI
import UIKit

enum L {
    // Background layers — adaptive light/dark
    static let bg = Color(UIColor(dynamicProvider: { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.04, green: 0.10, blue: 0.04, alpha: 1)   // #0A1A0A
            : UIColor(red: 0.96, green: 0.96, blue: 0.94, alpha: 1)   // #F5F5F0
    }))
    static let card = Color(UIColor(dynamicProvider: { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.15, blue: 0.07, alpha: 1)   // #121F12
            : UIColor(red: 1.00, green: 1.00, blue: 1.00, alpha: 1)   // #FFFFFF
    }))
    static let cardAlt = Color(UIColor(dynamicProvider: { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 0.10, green: 0.20, blue: 0.10, alpha: 1)   // #1A331A
            : UIColor(red: 0.92, green: 0.93, blue: 0.91, alpha: 1)   // #EBEDE8
    }))

    // Accent (same in both modes)
    static let green    = Color(red: 0.13, green: 0.77, blue: 0.37)   // #22C55E
    static let greenDim = Color(red: 0.08, green: 0.45, blue: 0.22)   // #0D7238
    static let gold     = Color(red: 0.98, green: 0.82, blue: 0.26)   // #FAD042
    static let red      = Color(red: 0.93, green: 0.26, blue: 0.21)   // #EE4236

    // Text — adaptive
    static let ink = Color(UIColor(dynamicProvider: { t in
        t.userInterfaceStyle == .dark
            ? UIColor.white
            : UIColor(red: 0.05, green: 0.10, blue: 0.05, alpha: 1)
    }))
    static let inkSoft = Color(UIColor(dynamicProvider: { t in
        t.userInterfaceStyle == .dark
            ? UIColor(white: 0.65, alpha: 1)
            : UIColor(white: 0.38, alpha: 1)
    }))
    static let hairline = Color(UIColor(dynamicProvider: { t in
        t.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.08)
            : UIColor(white: 0.0, alpha: 0.09)
    }))
}

// MARK: - Number Ball
struct NumberBall: View {
    let number: Int
    var isPower: Bool = false
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            Circle()
                .fill(isPower ? L.red : L.cardAlt)
                .overlay(Circle().strokeBorder(isPower ? L.red.opacity(0.5) : L.hairline, lineWidth: 1))
            Text("\(number)")
                .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                .foregroundStyle(isPower ? .white : L.ink)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Primary button
struct GreenButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(L.green, in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Card modifier
extension View {
    func lCard(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .background(L.card, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(L.hairline))
    }
}
