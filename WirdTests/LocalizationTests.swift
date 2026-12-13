import Foundation
import Testing
import WirdData
import WirdDomain
import WirdUI

struct LocalizationTests {
    static func catalogURL(_ name: String) -> URL {
        var url = URL(fileURLWithPath: #filePath)
        url.deleteLastPathComponent()
        url.deleteLastPathComponent()
        return url.appending(path: "Wird/Resources/\(name)")
    }

    static var catalogURL: URL { catalogURL("Localizable.xcstrings") }

    static func loadCatalog(_ url: URL = catalogURL) throws -> (sourceLanguage: String, strings: [String: Any]) {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw CatalogError.missing(url.path)
        }
        let data = try Data(contentsOf: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let sourceLanguage = root["sourceLanguage"] as? String,
              let strings = root["strings"] as? [String: Any]
        else {
            throw CatalogError.malformed(url.path)
        }
        return (sourceLanguage, strings)
    }

    enum CatalogError: Error, CustomStringConvertible {
        case missing(String)
        case malformed(String)

        var description: String {
            switch self {
            case let .missing(path):
                "No string catalog at \(path). It is the app target's, and the app does not build without it."
            case let .malformed(path):
                "The string catalog at \(path) is not a JSON object with `sourceLanguage` and `strings`."
            }
        }
    }

    @Test func everyWorkACompilationNamesHasItsNameInBothLanguages() throws {
        let reader = try CorpusReader(language: .english, translation: .english, bundle: .main)
        let proofs = try reader.programs().flatMap(\.practices).flatMap(\.proof)
        let works = try Set(reader.hadith(ids: Array(Set(proofs))).map(\.work.title))
        #expect(!works.isEmpty)
        #expect(try works.subtracting(Self.loadCatalog().strings.keys) == [])
    }

    @Test func noKeyCarriesArabicScript() throws {
        let catalog = try Self.loadCatalog()
        let leaked = catalog.strings.keys.filter(Self.containsArabicScript)
        #expect(
            leaked.isEmpty,
            """
            \(leaked.count) catalog key(s) carry Arabic script — corpus text has \
            reached the chrome layer. Render corpus strings with `ArabicText` or \
            `Text(verbatim:)`, never `Text(_:)`. Keys: \(leaked.sorted())
            """
        )
    }

    @Test func noSourceLanguageValueCarriesArabicScript() throws {
        let catalog = try Self.loadCatalog()
        var leaked: [String] = []
        for (key, entry) in catalog.strings {
            guard let value = Self.sourceValue(of: entry, in: catalog.sourceLanguage) else { continue }
            if Self.containsArabicScript(value) {
                leaked.append(key)
            }
        }
        #expect(leaked.isEmpty, "Source-language values carrying Arabic script: \(leaked.sorted())")
    }

    @Test func everyKeyResolvesToANonEmptySourceString() throws {
        let catalog = try Self.loadCatalog()
        #expect(catalog.sourceLanguage == "en")
        #expect(!catalog.strings.isEmpty)

        var empty: [String] = []
        for (key, entry) in catalog.strings {
            let resolved = Self.sourceValue(of: entry, in: catalog.sourceLanguage) ?? key
            if resolved.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                empty.append(key)
            }
        }
        #expect(empty.isEmpty, "Keys with an empty English value: \(empty.sorted())")
    }

    /// The four stand on pages that only the English app shows.
    @Test func everyTextHasItsArabic() throws {
        let catalog = try Self.loadCatalog()
        let without = catalog.strings.filter { _, entry in
            let arabic = ((entry as? [String: Any])?["localizations"] as? [String: Any])?["ar"] as? [String: Any]
            return arabic?.isEmpty != false
        }
        #expect(Set(without.keys) == [
            "Arabic", "One of Arabic and Translation stays on.", "Translation: Saheeh International", "Transliteration",
        ])
    }

    @Test func noKeyIsMarkedDoNotTranslate() throws {
        let catalog = try Self.loadCatalog()
        let flagged = catalog.strings.compactMap { key, value -> String? in
            guard let entry = value as? [String: Any],
                  entry["shouldTranslate"] as? Bool == false else { return nil }
            return key
        }
        #expect(flagged.isEmpty, "Untranslatable chrome with no debug screen to justify it: \(flagged.sorted())")
    }

    @Test func theCountedStringsAreStillPlurals() throws {
        let catalog = try Self.loadCatalog()
        for (key, entry) in catalog.strings {
            guard let entry = entry as? [String: Any],
                  !Self.pluralCategories(of: entry, in: "ar").isEmpty
            else { continue }
            let categories = Self.pluralCategories(of: entry, in: catalog.sourceLanguage)
            #expect(!categories.isEmpty, "\(key) is a plural in Arabic and a plain key in English")
            for site in categories.values {
                #expect(site.contains("one"), "\(key) is missing the English singular")
                #expect(site.contains("other"), "\(key) is missing the English plural")
            }
        }
    }

    @Test func anyTranslatedPluralDeclaresAllSixArabicCategories() throws {
        let catalog = try Self.loadCatalog()
        let arabicCategories: Set = ["zero", "one", "two", "few", "many", "other"]

        for (key, entry) in catalog.strings {
            guard let entry = entry as? [String: Any] else { continue }
            let declared = Self.pluralCategories(of: entry, in: "ar")
            for (site, categories) in declared {
                let missing = arabicCategories.subtracting(categories).sorted()
                #expect(
                    missing.isEmpty,
                    "\(key)\(site.isEmpty ? "" : " (\(site))") is missing Arabic plural categories: \(missing)"
                )
            }
        }
    }

    @Test func theArabicAppNameIsEitherAbsentOrReal() throws {
        let catalog = try Self.loadCatalog(Self.catalogURL("InfoPlist.xcstrings"))
        let entry = try #require(
            catalog.strings["CFBundleDisplayName"] as? [String: Any],
            "InfoPlist.xcstrings must carry CFBundleDisplayName — without it iOS falls back to CFBundleName."
        )
        let base = Self.sourceValue(of: entry, in: catalog.sourceLanguage)
        #expect(base?.isEmpty == false, "The base app name is empty.")

        guard let arabic = Self.sourceValue(of: entry, in: "ar") else { return }
        #expect(
            !arabic.isEmpty,
            """
            The Arabic app name is present but empty, which compiles to an empty override and renders \
            the app nameless on an Arabic device. Fill it, or delete the `ar` row so it falls back to \
            "\(base ?? "")".
            """
        )
        #expect(
            Self.containsArabicScript(arabic),
            "The Arabic app name carries no Arabic script — a transliteration in the `ar` row is not the Arabic name."
        )
    }

    @Test func aPureJoinKeepsItsOperandOrderInEveryLanguage() throws {
        let catalog = try Self.loadCatalog()
        let specifier = /%(\d+)\$@/

        for (key, entry) in catalog.strings {
            guard Self.isPureJoin(key) else { continue }
            let localizations = (entry as? [String: Any])?["localizations"] as? [String: Any] ?? [:]
            for (language, _) in localizations {
                guard let value = Self.sourceValue(of: entry, in: language) else { continue }
                let positions = value.matches(of: specifier).compactMap { Int($0.1) }
                guard !positions.isEmpty else { continue }
                #expect(
                    positions == positions.sorted(),
                    """
                    `\(key)` reorders its operands in `\(language)`: \(value). \
                    It is a pure join, so there is no grammar to serve — and the bidi \
                    algorithm already puts the first operand on the right in a \
                    right-to-left line. Reversing here reverses it twice.
                    """
                )
            }
        }
    }

    static func isPureJoin(_ key: String) -> Bool {
        let withoutSpecifiers = key.replacing(/%(\d+\$)?@|%lld/, with: "")
        return !withoutSpecifiers.isEmpty
            && !withoutSpecifiers.contains { $0.isLetter || $0.isNumber }
            && key.matches(of: /%(\d+\$)?@|%lld/).count > 1
    }

    static func pluralCategories(of entry: [String: Any], in language: String) -> [String: Set<String>] {
        guard let localizations = entry["localizations"] as? [String: Any],
              let localization = localizations[language] as? [String: Any]
        else { return [:] }

        func categories(_ container: Any?) -> Set<String>? {
            guard let container = container as? [String: Any],
                  let variations = container["variations"] as? [String: Any],
                  let plural = variations["plural"] as? [String: Any]
            else { return nil }
            return Set(plural.keys)
        }

        var found: [String: Set<String>] = [:]
        if let whole = categories(localization) {
            found[""] = whole
        }
        if let substitutions = localization["substitutions"] as? [String: Any] {
            for (name, substitution) in substitutions {
                if let plural = categories(substitution) {
                    found[name] = plural
                }
            }
        }
        return found
    }

    static func containsArabicScript(_ string: String) -> Bool {
        let ranges: [ClosedRange<UInt32>] = [
            0x0600 ... 0x06FF,
            0x0750 ... 0x077F,
            0x08A0 ... 0x08FF,
            0xFB50 ... 0xFDFF,
            0xFE70 ... 0xFEFF,
        ]
        return string.unicodeScalars.contains { scalar in
            ranges.contains { $0.contains(scalar.value) }
        }
    }

    static func sourceValue(of entry: Any, in sourceLanguage: String) -> String? {
        guard let entry = entry as? [String: Any],
              let localizations = entry["localizations"] as? [String: Any],
              let unit = localizations[sourceLanguage] as? [String: Any],
              let stringUnit = unit["stringUnit"] as? [String: Any]
        else { return nil }
        return stringUnit["value"] as? String
    }
}
