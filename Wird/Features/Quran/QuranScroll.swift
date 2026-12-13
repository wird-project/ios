import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// Scroll: every āyah one under the other. In a share a touch on an āyah marks the reading up to it, and one on an āyah
/// already read takes it back.
struct QuranScroll: View {
    @Binding var reading: MushafReading
    /// The room the end box takes at the foot.
    let foot: CGFloat
    /// What the bar says, said when the muṣḥaf opens.
    let title: String
    let act: (AyahAct, Int) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(NoteStore.self) private var notes
    @Environment(\.locale) private var locale
    @Environment(\.colorSchemeContrast) private var contrast
    @AppStorage(SettingKey.mushafArabic) private var arabic = true
    @AppStorage(SettingKey.mushafTranslation) private var translation = true
    @State private var read = ReadWords<Int>()
    @State private var isOpened = false
    @AccessibilityFocusState private var heard: Int?

    var body: some View {
        TextColumn(
            ids: ayat, current: reading.place, move: reading.place, foot: foot,
            settled: { reading.rest(at: $0) }, row: row
        )
        // Only where the column goes by itself: VoiceOver moves it too, as it reads on.
        .task(id: reading.leftAt) {
            if isOpened {
                try? await Task.sleep(for: .seconds(0.8))
            } else {
                isOpened = true
                await announcing(title)
            }
            if !Task.isCancelled {
                heard = reading.place
            }
        }
    }

    private var ayat: [Int] { reading.share?.ayat ?? corpus.parts.ayat }

    @ViewBuilder private func row(_ ayahID: Int) -> some View {
        if ayahID != ayat.first {
            TextDivider()
        }
        if Mushaf.beginsSurah(ayahID), let place = corpus.place(of: ayahID) {
            SurahStart(surah: place.ayah.surah)
                .padding(.top, 24)
                .padding(.bottom, 8)
        }
        block(ayahID)
    }

    private func block(_ ayahID: Int) -> some View {
        let words = ShownLines(arabic: arabic, translation: translation, transliteration: false)
            .of(read.of(ayahID, Practice(reading: ayahID), in: corpus, notes: notes))
        let isFaded = reading.isRead(ayahID) || reading.lookedUp.map { !$0.ayat.contains(ayahID) } == true
        return VStack(alignment: .leading, spacing: 8) {
            lines(words, of: ayahID)
                .contentShape(.rect)
                .onTapGesture { mark(upTo: ayahID) }
                .accessibilityElement(children: .combine)
                .accessibilityValue(reading.isRead(ayahID) ? Text("Complete") : Text(verbatim: ""))
                .accessibilityAddTraits(reading.share == nil ? [] : .isButton)
                .accessibilityAction { mark(upTo: ayahID) }
                .accessibilityFocused($heard, equals: ayahID)
            signs(of: ayahID, words)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 24)
        .opacity(isFaded ? .faded(in: contrast) : 1)
    }

    private func lines(_ words: PracticeWords, of ayahID: Int) -> some View {
        let main = words.main ?? 0
        return VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: Numerals.string(Mushaf.numberInSurah(ofAyah: ayahID), in: locale))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.readingTextSmall)
                .accessibilityHidden(true)
            words.basmalahLine
            ForEach(words.lines.indices, id: \.self) {
                PracticeLine(line: words.lines[$0], isQuran: true, size: $0 < main ? .second : .scroll)
            }
        }
    }

    private func signs(of ayahID: Int, _ words: PracticeWords) -> some View {
        let isBookmarked = reading.share == nil && places.bookmarks.contains { $0.ayahID == ayahID }
        return HStack {
            if reading.share != nil {
                Ring(reading.isRead(ayahID) ? 1 : 0, done: Text("Complete"), doneStyle: .secondary, width: 34)
                    .contentShape(.circle)
                    .onTapGesture { mark(upTo: ayahID) }
                    .accessibilityHidden(true)
            }
            Spacer()
            if isBookmarked {
                BookmarkSign()
            }
            AyahMenu(ayahID: ayahID, isBookmarked: isBookmarked, reading: $reading, words: words, act: act)
        }
    }

    private func mark(upTo ayahID: Int) {
        reading.toggle(upTo: ayahID)
        if let marked = reading.markedTo {
            let number = Numerals.string(Mushaf.numberInSurah(ofAyah: marked), in: locale)
            announce(String(localized: "Read up to Āyah \(number)"))
        }
    }
}

/// Where a sūrah begins: its name.
struct SurahStart: View {
    let surah: SurahReference

    @Environment(\.locale) private var locale

    var body: some View {
        Text(verbatim: surah.name(in: locale))
            .font(.title2.weight(.semibold))
            .accessibilityAddTraits(.isHeader)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
    }
}
