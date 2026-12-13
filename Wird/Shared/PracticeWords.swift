import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// The words of one Practice, as this reader sees them.
nonisolated struct PracticeWords: Equatable {
    enum Origin: Equatable {
        case quran, dhikr, note
    }

    struct Line: Equatable {
        let kind: HeldText.Kind
        let text: String
        /// A Qurʾān passage āyah by āyah, as VoiceOver goes through it.
        var ayat: [String] = []
    }

    let origin: Origin
    /// Every line shown while it is being said, in the order they stand.
    var lines: [Line]
    let reference: SpanLabel?
    /// Whether the words are a part of what the reference names.
    let isPartOfReference: Bool
    /// The Arabic as it is copied, or the Note's own words.
    let original: String?
    /// The hadith its short source is.
    let hadith: HadithText?
    /// A Qurʾān passage from its first āyah to its last, whatever the reference names it by.
    var passage: SpanLabel?
    /// Over a passage that starts a sūrah.
    var basmalah: Basmalah?

    /// The basmalah as the lines shown have it: with the Arabic where they hold it.
    var basmalahLine: BasmalahLine? {
        basmalah.map { BasmalahLine(basmalah: $0, showsArabic: lines.contains { $0.kind == .arabic }) }
    }

    /// The line that is largest, and alone shown before and after: the reader's own language, and Arabic where it has
    /// none.
    var main: Int? { lines.firstIndex { $0.kind == .translation } ?? lines.indices.first }

    /// Whether the corpus did not give them. A Note can be empty by itself.
    var didNotOpen: Bool { origin != .note && lines.isEmpty }

    static let empty = PracticeWords(
        origin: .dhikr, lines: [], reference: nil, isPartOfReference: false, original: nil, hadith: nil
    )
}

extension PracticeWords {
    @MainActor
    init(_ practice: Practice, in corpus: Corpus, notes: NoteStore) throws {
        try self.init(practice, using: corpus.reader(), in: corpus.language, note: notes.note(saidBy: practice))
    }

    /// Away from the screen where it is asked for there. The Note is the one the Practice says.
    nonisolated init(
        _ practice: Practice, using reader: any CorpusReading, in language: WirdLanguage, note: NoteText?
    ) throws {
        let isEnglish = language == .english
        switch practice.selection {
        case .note:
            let words = [note.map { $0.body.isEmpty ? $0.title : $0.body }].compactMap(\.self).filter { !$0.isEmpty }
            self.init(
                origin: .note,
                lines: words.map { Line(kind: .note, text: $0) },
                reference: nil,
                isPartOfReference: false,
                original: words.joined(separator: "\n\n"),
                hadith: nil
            )
        case let .dhikr(dhikrID):
            let dhikr = try reader.dhikr(id: dhikrID)
            try self.init(
                origin: dhikr?.verse == nil ? .dhikr : .quran,
                lines: Self.lines(
                    arabic: dhikr?.arabic,
                    translation: isEnglish ? dhikr?.translation : nil,
                    transliteration: isEnglish ? dhikr?.transliteration : nil
                ),
                reference: dhikr?.verse.flatMap { try SpanLabel.resolve($0, using: reader) },
                isPartOfReference: true,
                original: dhikr?.arabic,
                hadith: PracticeSource.resolve(practice, using: reader).hadith.first
            )
        default:
            let span = try reader.quranSpan(for: practice.selection)
            let translation = isEnglish ? try reader.quranTranslation(for: practice.selection)?.lines : nil
            try self.init(
                origin: .quran,
                lines: [
                    Line(kind: .arabic, text: span.displayText, ayat: span.ayat.map(\.displayText)),
                    translation.map { Line(kind: .translation, text: $0.joined(separator: " "), ayat: $0) },
                ].compactMap(\.self),
                reference: SpanLabel.resolve(practice.selection, using: reader),
                isPartOfReference: false,
                original: span.canonicalText,
                hadith: nil,
                passage: span.ayat.first.flatMap { first in
                    try span.ayat.last.flatMap { last in
                        try SpanLabel.resolve(.quranAyahRange(fromAyahID: first.id, toAyahID: last.id), using: reader)
                    }
                },
                basmalah: span.ayat.first.flatMap { try Basmalah.over($0.id, using: reader, in: language) }
            )
        }
    }

    private nonisolated static func lines(arabic: String?, translation: String?, transliteration: String?) -> [Line] {
        [
            arabic.map { Line(kind: .arabic, text: $0) },
            translation.map { Line(kind: .translation, text: $0) },
            transliteration.map { Line(kind: .transliteration, text: $0) },
        ].compactMap(\.self)
    }
}

extension NoteStore {
    /// The Note a Practice says. `nil` for any other, and for a Note that is gone.
    func note(saidBy practice: Practice) -> NoteText? {
        guard case let .note(id) = practice.selection else { return nil }
        return note(id: id)
    }
}

// MARK: - Where the words are from

extension PracticeWords {
    /// The small line under the words: where they stand in the Qurʾān, or that they are the reader's own.
    func source(in locale: Locale) -> String? {
        if origin == .note {
            return String(localized: "Note")
        }
        return reference.map { label in
            let name = label.name(in: locale)
            return isPartOfReference ? String(localized: "From \(name)") : name
        }
    }

    /// For VoiceOver to say which Practice this is.
    func opening(in locale: Locale) -> Text {
        let spoken = lines.first { $0.kind == .transliteration } ?? lines.first { $0.kind == .translation } ?? lines
            .first
        return .name(name(from: spoken, in: locale))
    }

    /// What it goes by in a list: its place in the Qurʾān, or its main line up to the first line break. It is never cut
    /// after some number of words, where the creed could end at its denial.
    func name(in locale: Locale) -> (text: String, isArabic: Bool) {
        name(from: main.map { lines[$0] }, in: locale)
    }

    /// What a list shows for it: its name, or that its text did not open.
    func listName(in locale: Locale) -> (text: String, isArabic: Bool) {
        didNotOpen
            ? (String(localized: "This text didn’t open.", locale: locale), false)
            : name(in: locale)
    }

    private func name(from line: Line?, in locale: Locale) -> (text: String, isArabic: Bool) {
        if origin == .quran, let source = source(in: locale) {
            return (source, locale.language.languageCode == .arabic)
        }
        return (line?.text.split(whereSeparator: \.isNewline).first.map(String.init) ?? "", line?.kind == .arabic)
    }

    /// How the end asks for a Qurʾān Practice left earlier. `nil` for any other, which goes by its number.
    func finishing(in locale: Locale) -> String? {
        guard let label = isSeveralParts ? passage : reference else { return nil }
        func ayah(_ key: String) -> String {
            SpanLabel.ayahNumber(key).written(in: locale)
        }
        switch label.reference {
        case let .ayah(key):
            return String(localized: "Finish Āyah \(ayah(key))")
        case let .ayahRange(from, through, true):
            return SpanLabel.ayahNumber(through) == SpanLabel.ayahNumber(from) + 1
                ? String(localized: LocalizedStringResource(
                    "reading.finish-ayat-two", defaultValue: "Finish Āyāt \(ayah(from))–\(ayah(through))"
                ))
                : String(localized: "Finish Āyāt \(ayah(from))–\(ayah(through))")
        case let .ayahRange(from, through, false):
            let sura = locale.language.languageCode == .arabic ? label.arabicName : label.latinName
            let (start, end) = (sura?.start ?? "", sura?.end ?? "")
            let range = String(localized: LocalizedStringResource(
                "reading.sura-range",
                defaultValue: "\(start) \(ayah(from)) to \(end) \(ayah(through))"
            ))
            return String(localized: "Finish \(range)")
        case let .surahRange(from, through):
            let (first, last) = (from.written(in: locale), through.written(in: locale))
            return through == from + 1
                ? String(localized: "Finish Sūrahs \(first) and \(last)")
                : String(localized: "Finish Sūrahs \(first) to \(last)")
        case .surah, .juz, .hizb:
            return String(localized: "Finish \(label.name(in: locale))")
        }
    }

    private var isSeveralParts: Bool {
        switch reference?.reference {
        case let .juz(from, through), let .hizb(from, through): from != through
        default: false
        }
    }

    /// The whole text as it is copied and shared: the Arabic, the translation and the short source, with nothing of the
    /// app's or of the count.
    func plain(in locale: Locale) -> String {
        let source = switch origin {
        case .note: String?.none
        case .quran: source(in: locale)
        case .dhikr: hadith?.title(in: locale)
        }
        return [original, lines.first { $0.kind == .translation }?.text, source]
            .compactMap(\.self)
            .joined(separator: "\n\n")
    }

    /// The whole text as it is shared. `nil` for a Note, which is never shared (docs/rules.md, the never-list, 8).
    func shared(in locale: Locale) -> String? {
        origin == .note ? nil : plain(in: locale)
    }
}
