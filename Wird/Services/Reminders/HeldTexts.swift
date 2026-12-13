import Foundation
import os
import WirdDomain
import WirdStore
import WirdUI

/// The words reminders carry, to be read where one is held open. Each Program's are kept until what they are made of
/// changes: every rebuild asks for all of them.
final class HeldTexts {
    private let corpus: Corpus
    private let notes: NoteStore
    private let openings: Openings
    private var kept: [ContentID: Kept] = [:]

    private struct Kept {
        let asked: AskedTexts
        let data: Data
    }

    init(corpus: Corpus, notes: NoteStore, openings: Openings) {
        self.corpus = corpus
        self.notes = notes
        self.openings = openings
    }

    /// Each Program's texts. Those that changed are made away from the screen, and one that could not be read is tried
    /// again the next time.
    func data(of entries: [MyWirdEntry]) async -> [ContentID: Data] {
        let asked = Dictionary(entries.map { ($0.program.id, texts(of: $0)) }) { first, _ in first }
        kept = kept.filter { asked[$0.key] == $0.value.asked }
        var data = kept.mapValues(\.data)
        let missing = asked.filter { kept[$0.key] == nil }
        guard !missing.isEmpty, let reader = corpus.read("The texts for reminders", { $0 }) else { return data }

        for (id, made) in await MadeTexts.made(of: missing, using: reader, in: corpus.language) {
            data[id] = made.data
            if made.isWhole, let asked = missing[id] {
                kept[id] = Kept(asked: asked, data: made.data)
            }
        }
        return data
    }

    /// A reading in shares is told by its next share, and left out where it has none.
    private func texts(of entry: MyWirdEntry) -> AskedTexts {
        AskedTexts(
            texts: entry.program.practices.compactMap { practice in
                guard let unit = practice.share?.unit else {
                    return AskedTexts.Text(
                        said: practice, count: practice.counting.number, note: notes.note(saidBy: practice), share: nil
                    )
                }
                guard let share = openings.remindedShare(of: entry) else { return nil }
                let said = Practice(
                    id: practice.id,
                    selection: .quranAyahRange(fromAyahID: share.ayat.lowerBound, toAyahID: share.ayat.upperBound),
                    goal: nil, proof: []
                )
                return AskedTexts.Text(
                    said: said, count: practice.counting.number, note: nil,
                    share: .init(title: openings.title(of: share, locale: corpus.language.locale), unit: unit)
                )
            },
            isOnlyOne: entry.program.practices.count == 1,
            quranRevision: corpus.quranRevision
        )
    }
}

/// What a Program's texts are made of. The same again, they are the same.
private nonisolated struct AskedTexts: Equatable {
    struct Text: Equatable {
        let said: Practice
        let count: Int?
        /// The Note it says, where it is one.
        let note: NoteText?
        let share: Share?
    }

    struct Share: Equatable {
        let title: String?
        let unit: WirdDomain.Share.Unit
    }

    let texts: [Text]
    let isOnlyOne: Bool
    /// Which Qurʾān they are read from.
    let quranRevision: Int
}

/// A Program's texts as its reminder carries them.
private nonisolated struct MadeTexts {
    let data: Data
    /// Whether every text could be read.
    let isWhole: Bool

    @concurrent static func made(
        of asked: [ContentID: AskedTexts], using reader: any CorpusReading, in language: WirdLanguage
    ) async -> [ContentID: MadeTexts] {
        let maker = HeldTextMaker(reader: reader, strings: ReaderStrings(language.locale))
        return asked.mapValues { MadeTexts($0, by: maker) }
    }

    private init(_ asked: AskedTexts, by maker: HeldTextMaker) {
        let texts = asked.texts.map { maker.text($0, isOnlyOne: asked.isOnlyOne) }
        do {
            data = try JSONEncoder().encode(
                HeldOpen(texts: texts, isRightToLeft: maker.strings.language == .arabic)
            )
            isWhole = !texts.contains { $0.failed != nil }
        } catch {
            Logger.app.error("A reminder's texts could not be kept: \(error.kind, privacy: .public)")
            (data, isWhole) = (Data(), false)
        }
    }
}

private nonisolated struct HeldTextMaker {
    let reader: any CorpusReading
    let strings: ReaderStrings

    /// A Practice's words, or a Qurʾān passage longer than one printed page named in their place.
    func text(_ asked: AskedTexts.Text, isOnlyOne: Bool) -> HeldText {
        let said = asked.said
        do {
            let words = try PracticeWords(said, using: reader, in: strings.language, note: asked.note)
            let count = asked.count.map { strings.string("\($0) times") }
            guard said.selection.corpus == .quran, let reference = words.reference,
                  let extent = try reader.mushafExtent(for: said.selection), extent.lines > 15
            else {
                return HeldText(
                    isQuran: words.origin == .quran,
                    lines: words.lines.map { HeldText.Line(kind: $0.kind, text: $0.text) },
                    count: count
                )
            }
            let isByPart = asked.share.map { [.juz, .hizb].contains($0.unit) } ?? reference.isJuzOrHizb
            return HeldText(isQuran: true, lines: [], count: count, named: named(
                asked.share?.title ?? reference.name(in: strings.locale),
                reference, isByPart ? words.passage : nil, extent.pages
            ))
        } catch {
            Logger.app.error("A reminder's text could not be read: \(error.kind, privacy: .public)")
            return HeldText(
                isQuran: false,
                lines: [],
                count: nil,
                failed: isOnlyOne
                    ? strings.string("This text didn’t open.")
                    : strings.string("This text didn’t open. The others are there.")
            )
        }
    }

    /// «Juzʾ 12 · Hūd 6 to Yūsuf 52 · Pages 222 to 241»; a whole sūrah is led by its name as the print writes it.
    private func named(
        _ reading: String, _ reference: SpanLabel, _ passage: SpanLabel?, _ pages: ClosedRange<Int>
    ) -> HeldText.Named {
        let locale = strings.locale
        var sign: Int?
        if case let .surah(id, _) = reference.reference {
            sign = id
        }
        let (first, last) = (
            Numerals.string(pages.lowerBound, in: locale),
            Numerals.string(pages.upperBound, in: locale)
        )
        return HeldText.Named(
            sign: sign,
            reading: reading,
            part: passage?.name(in: locale),
            pages: pages.count == 2
                ? String(localized: LocalizedStringResource(
                    "part.pages-two",
                    defaultValue: "Pages \(first) and \(last)", locale: locale
                ))
                : String(localized: "Pages \(first) to \(last)", locale: locale)
        )
    }
}

private nonisolated extension SpanLabel {
    var isJuzOrHizb: Bool {
        switch reference {
        case .juz, .hizb: true
        default: false
        }
    }
}
