import SwiftUI

enum L {
    // Background layers
    static let bg      = Color(red: 0.04, green: 0.10, blue: 0.04)   // #0A1A0A very dark green
    static let card    = Color(red: 0.07, green: 0.15, blue: 0.07)   // #121F12
    static let cardAlt = Color(red: 0.10, green: 0.20, blue: 0.10)   // #1A331A

    // Accent
    static let green    = Color(red: 0.13, green: 0.77, blue: 0.37)  // #22C55E bright green
    static let greenDim = Color(red: 0.08, green: 0.45, blue: 0.22)  // #0D7238
    static let gold     = Color(red: 0.98, green: 0.82, blue: 0.26)  // #FAD042 jackpot gold

    // Text
    static let ink     = Color.white
    static let inkSoft = Color(white: 0.65)
    static let hairline = Color(white: 1.0, opacity: 0.08)

    // Red powerball
    static let red = Color(red: 0.93, green: 0.26, blue: 0.21)  // #EE4236
}

// Number ball view
struct NumberBall: View {
    let number: Int
    var isPower: Bool = false
    var size: CGFloat = 36

    var body: some View {
        ZStack {
            Circle()
                .fill(isPower ? L.red : Color(white: 0.18))
                .overlay(Circle().strokeBorder(isPower ? L.red.opacity(0.5) : Color(white: 0.3), lineWidth: 1))
            Text("\(number)")
                .font(.system(size: size * 0.42, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

// Primary button style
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

// Card modifier
extension View {
    func lCard(padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .background(L.card, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(L.hairline))
    }
}
