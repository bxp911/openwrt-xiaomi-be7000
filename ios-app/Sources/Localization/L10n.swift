import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case vi = "vi"
    case en = "en"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .vi: return "Tiếng Việt"
        case .en: return "English"
        }
    }
    var shortBadge: String { rawValue.uppercased() }
}

final class LocalizationManager: ObservableObject {
    @AppStorage("app_language") var languageRaw: String = AppLanguage.vi.rawValue {
        didSet { objectWillChange.send() }
    }

    var language: AppLanguage {
        get { AppLanguage(rawValue: languageRaw) ?? .vi }
        set { languageRaw = newValue.rawValue }
    }

    func toggle() {
        language = (language == .vi) ? .en : .vi
    }

    func t(_ vi: String, _ en: String) -> String {
        language == .vi ? vi : en
    }
}
