import Foundation
import Observation

@Observable
final class LanguageManager {
    var locale: Locale

    init() {
        locale = Locale(identifier: Self.resolvedIdentifier(UserPrefs.locale))
    }

    func set(_ code: String) {
        UserPrefs.locale = code
        locale = Locale(identifier: Self.resolvedIdentifier(code))
    }

    private static func resolvedIdentifier(_ code: String) -> String {
        switch code {
        case "zh": return "zh-Hans"
        case "pt": return "pt-BR"
        default:   return code
        }
    }
}
