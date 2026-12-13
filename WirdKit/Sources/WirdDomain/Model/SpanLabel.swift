/// The parts of a Qurʾān span's citation, uncomposed.
public struct SpanLabel: Equatable, Sendable {
    /// nil for a juzʾ or a ḥizb, which is a division of the muṣḥaf rather than a named surah.
    public var arabicName: SpanName?
    /// The name in Latin letters, empty where the Qurʾān's file has none.
    public var latinName: SpanName?
    /// Which āyāt, sūrahs or divisions it is.
    public var reference: SpanReference

    public init(arabicName: SpanName?, latinName: SpanName?, reference: SpanReference) {
        self.arabicName = arabicName
        self.latinName = latinName
        self.reference = reference
    }
}

public extension SpanLabel {
    /// `nil` for a dhikr or Note selection, or when the corpus has no row for the span.
    static func resolve(_ selection: Selection, using reader: any CorpusReading) throws -> SpanLabel? {
        switch selection {
        case .dhikr, .note: nil
        case let .quranAyah(ayahID): try reader.ayahReference(ayahID: ayahID).map(label)
        case let .quranAyahRange(first, last): try ayat(from: first, to: last, using: reader)
        case let .quranSurah(surahID): try surahs(from: surahID, to: surahID, using: reader)
        case let .quranSurahRange(start, count): try surahs(from: start, to: start + count - 1, using: reader)
        case let .quranJuz(juzID): division(.juz(from: juzID, through: juzID))
        case let .quranJuzRange(start, count): division(.juz(from: start, through: start + count - 1))
        case let .quranHizb(hizbID): division(.hizb(from: hizbID, through: hizbID))
        case let .quranHizbRange(start, count): division(.hizb(from: start, through: start + count - 1))
        }
    }

    private static func ayat(from firstID: Int, to lastID: Int, using reader: any CorpusReading) throws -> SpanLabel? {
        guard let first = try reader.ayahReference(ayahID: firstID),
              let last = try reader.ayahReference(ayahID: lastID)
        else { return nil }
        return spanning(first, through: last)
    }

    private static func surahs(
        from firstID: Int, to lastID: Int, using reader: any CorpusReading
    ) throws -> SpanLabel? {
        guard let first = try reader.surahReference(surahID: firstID),
              let last = try reader.surahReference(surahID: lastID)
        else { return nil }
        return label(from: first, to: last)
    }

    private static func label(for ayah: AyahReference) -> SpanLabel {
        SpanLabel(
            arabicName: SpanName(start: ayah.surah.arabicName),
            latinName: SpanName(start: ayah.surah.nameSimple),
            reference: .ayah(verseKey: ayah.verseKey)
        )
    }

    private static func division(_ reference: SpanReference) -> SpanLabel {
        SpanLabel(arabicName: nil, latinName: nil, reference: reference)
    }

    private static func label(for surah: SurahReference) -> SpanLabel {
        SpanLabel(
            arabicName: SpanName(start: surah.arabicName),
            latinName: SpanName(start: surah.nameSimple),
            reference: .surah(id: surah.id, ayahCount: surah.ayahCount)
        )
    }

    /// The label two known ends carry, for a caller that already holds them — a juzʾ's extent, a range being chosen.
    static func spanning(_ first: AyahReference, through last: AyahReference) -> SpanLabel {
        let sameSurah = first.surah.id == last.surah.id
        return SpanLabel(
            arabicName: SpanName(start: first.surah.arabicName, end: sameSurah ? nil : last.surah.arabicName),
            latinName: SpanName(start: first.surah.nameSimple, end: sameSurah ? nil : last.surah.nameSimple),
            reference: .ayahRange(
                from: first.verseKey,
                through: sameSurah ? String(last.ayahInSurah) : last.verseKey,
                withinSurah: sameSurah
            )
        )
    }

    private static func label(from first: SurahReference, to last: SurahReference) -> SpanLabel {
        guard first.id != last.id else { return label(for: first) }
        return SpanLabel(
            arabicName: SpanName(start: first.arabicName, end: last.arabicName),
            latinName: SpanName(start: first.nameSimple, end: last.nameSimple),
            reference: .surahRange(from: first.id, through: last.id)
        )
    }
}
