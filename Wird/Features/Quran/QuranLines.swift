import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// Lines: an āyah a line, the one read centred. Read freely a touch does nothing; in a share it marks the āyah read and
/// moves on, and a swipe moves on without marking.
struct QuranLines: View {
    @Binding var reading: MushafReading
    /// How high the end box stands, while it does.
    let box: CGFloat?
    /// What the bar says, said when the muṣḥaf opens.
    let title: String
    let act: (AyahAct, Int) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(NoteStore.self) private var notes
    @ScaledMetric(relativeTo: .title2) private var glimpse: CGFloat = 60
    @AppStorage(SettingKey.mushafArabic) private var arabic = true
    @AppStorage(SettingKey.mushafTranslation) private var translation = true
    @State private var read = ReadWords<Int>()
    @State private var isOpened = false
    @AccessibilityFocusState private var heard: Int?

    /// The share's āyāt with those of earlier openings, or the whole Qur'an's read freely.
    private var ayat: [Int] { reading.share?.ayat ?? corpus.parts.ayat }

    var body: some View {
        let ayat = ayat
        GeometryReader { proxy in
            ReadingList(
                count: ayat.count,
                current: ayat.firstIndex(of: reading.place) ?? 0,
                line: ReadingLine(in: proxy, glimpse: glimpse, box: box),
                hasEnd: true,
                hasCounter: false,
                touch: { $reading.complete(reading.place) },
                swipe: { $reading.step($0, from: reading.place, in: ayat) },
                holds: { _ in },
                lineHides: { _ in },
                row: { index, shown, leavesUp in row(ayat[index], at: index, from: index - shown, leavesUp) },
                held: { EmptyView() },
                lifted: { EmptyView() }
            )
        }
        .task(id: reading.place) {
            if isOpened {
                // The list moves for half a second.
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

    private func row(_ ayahID: Int, at index: Int, from distance: Int, _ leavesUp: Bool) -> some View {
        var words = ShownLines(arabic: arabic, translation: translation, transliteration: false)
            .of(read.of(ayahID, Practice(reading: ayahID), in: corpus, notes: notes))
        let basmalah = words.basmalahLine
        words.basmalah = nil
        let isBookmarked = reading.share == nil && places.bookmarks.contains { $0.ayahID == ayahID }
        return VStack(spacing: 0) {
            if Mushaf.beginsSurah(ayahID), let place = corpus.place(of: ayahID) {
                VStack(spacing: 16) {
                    if index > 0 {
                        Divider()
                    }
                    SurahStart(surah: place.ayah.surah)
                    basmalah
                    Divider()
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .modifier(Fading(distance: distance > 0 ? distance - 1 : distance))
                .accessibilityHidden(distance != 0)
            }
            AyahLine(
                words: words,
                distance: distance,
                leavesUp: leavesUp,
                isRead: reading.share.map { _ in reading.isRead(ayahID) },
                isBookmarked: isBookmarked,
                complete: { $reading.complete(ayahID) },
                previous: index > 0 ? { $reading.step(-1, from: ayahID, in: ayat) } : nil,
                next: index + 1 < ayat.count ? { $reading.step(1, from: ayahID, in: ayat) } : nil,
                menu: AyahMenu(ayahID: ayahID, isBookmarked: isBookmarked, reading: $reading, words: words, act: act)
            )
            .equatable()
            .accessibilityFocused($heard, equals: ayahID)
        }
    }
}

/// Where one sūrah gives way to the next in Lines: whole while the āyah on either side of it is read, and further on as
/// faint and blurred as the āyāt around it, step by step. It never unfolds, so its lines never break anew.
private struct Fading: ViewModifier {
    let distance: Int

    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(strength)
            .blur(radius: blur)
    }

    private var strength: Double {
        if distance == 0 {
            return 1
        }
        return contrast == .increased ? 0.6 : distance < 0 ? .practicePast : .practiceNext
    }

    private var blur: CGFloat {
        guard contrast != .increased, !reduceTransparency, !reduceMotion else { return 0 }
        return CGFloat(min(3, distance < 0 ? -distance : max(0, distance - 1))) * 1.3
    }
}
