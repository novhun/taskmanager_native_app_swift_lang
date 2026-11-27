import Foundation
import Observation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case en
    case km
    case zh

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .en: "English"
        case .km: "ភាសាខ្មែរ"
        case .zh: "中文"
        }
    }

    var subtitle: String {
        switch self {
        case .en: "English"
        case .km: "Khmer"
        case .zh: "Simplified Chinese"
        }
    }

    var localeIdentifier: String {
        switch self {
        case .en: "en"
        case .km: "km"
        case .zh: "zh-Hans"
        }
    }
}

@Observable
final class LocalizationManager {
    private static let storageKey = "appLanguageCode"

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.storageKey)
            loadSelectedLanguage()
        }
    }

    private var translations: [String: String] = [:]
    private var fallbackTranslations: [String: String] = [:]

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey) ?? AppLanguage.en.rawValue
        let initial = AppLanguage(rawValue: saved) ?? .en
        self.language = initial
        self.fallbackTranslations = Self.loadDictionary(for: .en)
        self.translations = initial == .en ? self.fallbackTranslations : Self.loadDictionary(for: initial)
    }

    func t(_ key: String) -> String {
        translations[key] ?? fallbackTranslations[key] ?? key
    }

    func t(_ key: String, _ value: Int) -> String {
        String(format: t(key), locale: Locale(identifier: language.localeIdentifier), value)
    }

    func t(_ key: String, _ value: String) -> String {
        String(format: t(key), locale: Locale(identifier: language.localeIdentifier), value)
    }

    func localizedListName(_ rawName: String) -> String {
        switch rawName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "work": return t("list_work")
        case "personal": return t("list_personal")
        case "errands": return t("list_errands")
        default: return rawName
        }
    }

    func localizedTagName(_ rawTag: String) -> String {
        switch rawTag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "roadmap": return t("tag_roadmap")
        case "design": return t("tag_design")
        case "health": return t("tag_health")
        case "shopping": return t("tag_shopping")
        case "engineering": return t("tag_engineering")
        case "reading": return t("tag_reading")
        default: return rawTag
        }
    }

    private func loadSelectedLanguage() {
        if language == .en {
            translations = fallbackTranslations
        } else {
            translations = Self.loadDictionary(for: language)
        }
    }

    private static func loadDictionary(for language: AppLanguage) -> [String: String] {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: language.rawValue, withExtension: "json", subdirectory: "assets/lang"),
            Bundle.main.url(forResource: language.rawValue, withExtension: "json", subdirectory: "lang"),
            Bundle.main.url(forResource: language.rawValue, withExtension: "json")
        ]

        for case let url? in candidates {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode([String: String].self, from: data) {
                return decoded
            }
        }
        return [:]
    }
}
