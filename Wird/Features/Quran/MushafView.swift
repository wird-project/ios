import SwiftUI
import WirdDomain
import WirdStore

/// Page: the printed page, turned by a swipe either way.
struct MushafView: View {
    @Binding var reading: MushafReading
    /// The page the reading stands at.
    let page: Int
    let share: ShareReading?
    /// What the bar says, said when the muṣḥaf opens.
    let title: String
    let act: (AyahAct, Int) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl

    /// The page VoiceOver or Switch Control scrolled to.
    @State private var scrolledTo: Int?
    /// The āyah VoiceOver is at, or is taken to: the one opened once its place is said, and the first of a page turned
    /// to. Moving on to the next page's turns to it.
    @State private var heard: Int?
    /// Where the finger goes: 1 to the right, which is on in an Arabic book, -1 back, and 0 up or down.
    @GestureState private var pull: Int?

    private var isAssisted: Bool { voiceOver || switchControl }

    /// In a share, from the reading's first page: what earlier openings read stays to look back at. Read freely, the
    /// whole muṣḥaf.
    private var pages: ClosedRange<Int> {
        guard let share else { return Mushaf.pages }
        let first = share.range.ayat.first.flatMap { corpus.place(of: $0.id)?.page } ?? share.pages.lowerBound
        return min(first, share.pages.lowerBound) ... share.pages.upperBound
    }

    var body: some View {
        turning
            .environment(\.heardAyah, $heard)
            .onChange(of: page) { AccessibilityNotification.PageScrolled(spokenPage).post() }
            .onChange(of: heard) {
                if let heard, pages.contains(page + 1), corpus.ayat(onPage: page + 1)?.contains(heard) == true {
                    arrive(at: page + 1)
                }
            }
            .task {
                guard voiceOver else { return }
                await announcing(title)
                heard = reading.place
            }
    }

    private var spokenPage: String { String(localized: "Page \(Numerals.string(page, in: locale))") }

    @ViewBuilder private var turning: some View {
        if isAssisted {
            slides
        } else {
            fades
        }
    }

    private func slot(_ number: Int) -> some View {
        MushafSlot(
            number: number, marks: marks,
            touch: { $0.map { act(.stopHere, $0.id) } }, act: { act($0, $1.id) }
        )
        .equatable()
    }

    /// As Apple Books' Fast Fade. The pages beside the one read are already there, so a turn waits for nothing.
    private var fades: some View {
        ZStack {
            ForEach((page - 1 ... page + 1).filter(pages.contains), id: \.self) { number in
                slot(number)
                    .opacity(number == page ? 1 : 0)
                    .accessibilityHidden(number != page)
            }
        }
        .animation(.easeOut(duration: 0.2), value: page)
        .contentShape(.rect)
        .simultaneousGesture(
            DragGesture(minimumDistance: 20).updating($pull) { drag, pull, _ in
                guard pull == nil else { return }
                let way = drag.translation
                pull = abs(way.width) > abs(way.height) ? (way.width > 0 ? 1 : -1) : 0
            }
        )
        .onChange(of: pull) {
            if let pull, pull != 0 {
                turn(by: pull)
            }
        }
    }

    /// VoiceOver and Switch Control turn pages by scrolling.
    private var slides: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(pages, id: \.self) { number in
                    slot(number)
                        .containerRelativeFrame([.horizontal, .vertical])
                        // The next page is there to move on to, past the last āyah of this one.
                        .accessibilityElement(children: .contain)
                        .accessibilityHidden(number != page && number != page + 1)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $scrolledTo)
        .scrollIndicators(.hidden)
        .scrollEdgeEffectHidden(true, for: .top)
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear { scrolledTo = page }
        .onChange(of: page) { scrolledTo = page }
        .onDisappear(perform: scrolled)
        .onScrollPhaseChange { _, phase in
            if phase == .idle {
                scrolled()
            }
        }
    }

    private func scrolled() {
        guard let scrolledTo, scrolledTo != page else { return }
        arrive(at: scrolledTo)
    }

    /// No page stands after a share's last to scroll to, so its end comes with it.
    private func arrive(at number: Int) {
        turn(to: number)
        if number == share?.pages.upperBound {
            reading.end()
        }
    }

    /// Past a share's last page is its end; back from the end is its last page again.
    private func turn(by step: Int) {
        if reading.isEnded {
            if step < 0 {
                reading.leaveEnd()
            }
        } else if let share, page + step > share.pages.upperBound {
            reading.end()
        } else if pages.contains(page + step) {
            turn(to: page + step)
        }
    }

    private func turn(to next: Int) {
        guard let left = corpus.ayat(onPage: page)?.lowerBound, let ayat = corpus.ayat(onPage: next) else { return }
        reading.turn(from: left, to: ayat)
        heard = ayat.lowerBound
    }

    /// In a share the place is the line under its āyah's sign, and the page stays in full ink.
    private var marks: MushafMarks {
        let isFree = reading.share == nil
        return MushafMarks(
            stopped: isFree ? reading.free.place.flatMap { $0.isMarked ? $0.ayahID : nil } : reading.readTo,
            bookmarked: isFree ? Set(places.bookmarks.map(\.ayahID)) : nil, lookedUp: reading.lookedUp
        )
    }
}

nonisolated extension EnvironmentValues {
    @Entry var heardAyah: Binding<Int?> = .constant(nil)
}
