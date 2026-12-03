import SwiftUI

@Observable
class AppSettings {
    static let shared = AppSettings()

    var language: Lang = Lang(rawValue: UserDefaults.standard.string(forKey: "ll.lang") ?? "en") ?? .english {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "ll.lang") }
    }
    var scheme: SchemeChoice = SchemeChoice(rawValue: UserDefaults.standard.string(forKey: "ll.scheme") ?? "dark") ?? .dark {
        didSet { UserDefaults.standard.set(scheme.rawValue, forKey: "ll.scheme") }
    }

    enum Lang: String, CaseIterable {
        case english = "en"
        case spanish = "es"
        var label: String {
            switch self {
            case .english: return "English"
            case .spanish: return "Español"
            }
        }
    }

    enum SchemeChoice: String, CaseIterable {
        case system, dark, light
        var label: String {
            switch self {
            case .system: return "System"
            case .dark:   return "Dark"
            case .light:  return "Light"
            }
        }
        var cs: ColorScheme? {
            switch self {
            case .system: return nil
            case .dark:   return .dark
            case .light:  return .light
            }
        }
    }
}

/// Quick localized string: ls("English", "Español")
func ls(_ en: String, _ es: String) -> String {
    AppSettings.shared.language == .spanish ? es : en
}
