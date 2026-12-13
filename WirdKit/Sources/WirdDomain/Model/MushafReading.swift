import Foundation

/// The muṣḥaf while it stands open: the place, what of a share is marked read, what was looked up, and where the jumps
/// left from. Page, Lines and Scroll only show it.
public struct MushafReading: Sendable, Equatable {
    /// A share of a reading in shares.
    public struct Share: Sendable, Equatable {
        /// The reading's āyāt from its first to the share's last: those of earlier openings stay, to look back at.
        public let ayat: [Int]
        /// The share's own first āyah.
        public let first: Int

        public init(ayat: [Int], first: Int) {
            self.ayat = ayat
            self.first = first
        }

        /// The share's last āyah.
        public var last: Int { ayat.last ?? first }
        /// Where the reader can go: from the reading's first āyah to the share's last.
        public var bounds: ClosedRange<Int> { min(ayat.first ?? first, first) ... max(last, first) }
        /// Where the last opening stopped.
        public var readBefore: Int? { ayah(before: first) }

        func ayah(before ayahID: Int) -> Int? {
            ayat.last { $0 < ayahID }
        }
    }

    /// What was looked up, or found by its words. It stands out from the rest until the reader moves off it.
    public struct LookUp: Sendable, Equatable {
        /// The āyāt it runs over.
        public let ayat: ClosedRange<Int>
        /// What was typed in Search, where its words found it.
        public let typed: String?

        public init(ayat: ClosedRange<Int>, typed: String? = nil) {
            self.ayat = ayat
            self.typed = typed
        }
    }

    private struct Left: Equatable {
        let place: Int
        let lookedUp: LookUp?
    }

    /// The āyah read now: in Page the one the page begins with, or the one that was gone to.
    public private(set) var place: Int
    /// The share read, or `nil` read freely.
    public let share: Share?
    /// The place kept of a reading outside any Program.
    public private(set) var free: FreeReading
    /// In a share, the last āyah marked read in this opening.
    public private(set) var markedTo: Int?
    /// What stands out, if anything does.
    public private(set) var lookedUp: LookUp?
    /// Whether the share's end is reached, with its question what next.
    public private(set) var isEnded = false
    private var jumps: [Left] = []
    /// It was opened to look something up, so it keeps no place until the reader marks one.
    private let isLook: Bool

    /// A reading opened at an āyah, going on from a kept place or not.
    public init(
        at place: Int, goingOnFrom recent: RecentPlace? = nil, lookingUp passage: ClosedRange<Int>? = nil,
        share: Share? = nil
    ) {
        self.place = place
        self.share = share
        free = FreeReading(goingOnFrom: recent)
        lookedUp = passage.map { LookUp(ayat: $0) }
        isLook = passage != nil
    }

    // MARK: - What it shows

    /// Up to where the share is read: marked in this opening, or where the last one stopped.
    public var readTo: Int? { markedTo ?? share?.readBefore }

    /// The āyah the last jump left, for the way back.
    public var leftAt: Int? { jumps.last?.place }

    /// Whether an āyah of the share is read.
    public func isRead(_ ayahID: Int) -> Bool {
        share != nil && readTo.map { ayahID <= $0 } == true
    }

    /// Whether an āyah can be gone to: in a share, from the reading's first to the share's last.
    public func holds(_ ayahID: Int) -> Bool {
        share?.bounds.contains(ayahID) ?? true
    }

    // MARK: - Moving

    /// A page was turned to, from the one that begins with `left`. In a share that marks the page left as read, and
    /// nothing where a jump skipped āyāt before it: only a touch on an āyah, or the way back, goes on from there
    /// (docs/rules.md, the never-list, 10).
    public mutating func turn(from left: Int, to page: ClosedRange<Int>) {
        isEnded = false
        if let share {
            let isNext = share.ayah(before: left) ?? 0 <= readTo ?? 0
            if isNext {
                jumps = []
            }
            if isNext, let read = share.ayah(before: page.lowerBound), read > readTo ?? 0 {
                markedTo = read
            }
            settle(at: min(max(page.lowerBound, share.bounds.lowerBound), share.last), showing: page)
        } else {
            jumps = []
            settle(at: page.lowerBound, showing: page)
        }
    }

    /// Went on to another āyah, or back to one.
    public mutating func move(to ayahID: Int) {
        guard ayahID != place else { return }
        isEnded = false
        rest(at: ayahID)
    }

    /// Scrolled, and came to rest with this āyah at the top. Read freely the place goes along, a marked one too.
    public mutating func rest(at ayahID: Int) {
        free.leaveMark(for: ayahID)
        settle(at: ayahID, showing: ayahID ... ayahID)
    }

    private mutating func settle(at ayahID: Int, showing shown: ClosedRange<Int>) {
        place = ayahID
        if lookedUp?.ayat.overlaps(shown) == false {
            lookedUp = nil
        }
        if share == nil, !isLook || free.place != nil {
            free.move(to: ayahID)
        }
    }

    /// Went elsewhere from Contents or Search. The place left stays a reading of its own, and the new one becomes one
    /// once the reader reads on there, or goes on with the place already kept there.
    public mutating func jump(to ayahID: Int, finding typed: String? = nil, keptThere: RecentPlace? = nil) {
        guard holds(ayahID), ayahID != place else { return }
        isEnded = false
        free.jump(to: share == nil && !isLook ? keptThere : nil)
        jumps.append(Left(place: place, lookedUp: lookedUp))
        place = ayahID
        lookedUp = typed.map { LookUp(ayat: ayahID ... ayahID, typed: $0) }
    }

    /// An āyah of the page that stands open was found by its words: nothing turns.
    public mutating func find(_ ayahID: Int, typed: String) {
        lookedUp = LookUp(ayat: ayahID ... ayahID, typed: typed)
    }

    /// Back to where the last jump left from.
    public mutating func goBack() {
        guard let last = jumps.popLast() else { return }
        free.goBack()
        isEnded = false
        place = last.place
        lookedUp = last.lookedUp
    }

    // MARK: - Marking

    /// «I Stopped Here»: read up to this āyah, and no further.
    public mutating func stop(at ayahID: Int) {
        isEnded = false
        if share == nil {
            free.mark(ayahID)
        } else {
            markedTo = ayahID
        }
    }

    /// In a share, marks the āyah read now and goes on to the next, or to the end after the last. One that an earlier
    /// opening read is only passed. Says whether it marked it.
    @discardableResult
    public mutating func complete() -> Bool {
        guard let share, !isEnded else { return false }
        let isNew = place >= share.first
        if isNew {
            markedTo = place
            isEnded = place == share.last
        }
        if !isEnded, let next = share.ayat.first(where: { $0 > place }) {
            move(to: next)
        }
        return isNew
    }

    /// In a share, marks every āyah up to this one read; one already read is taken back, with those after it.
    public mutating func toggle(upTo ayahID: Int) {
        guard let share else { return }
        markedTo = isRead(ayahID) ? share.ayah(before: ayahID) : ayahID
        isEnded = markedTo == share.last
    }

    /// The share was marked read elsewhere while it stands open.
    public mutating func follow(_ ayahID: Int) {
        markedTo = ayahID
    }

    // MARK: - The end

    /// Turned past the share's last page. The end asks what next, and only Done reads the share through.
    public mutating func end() {
        isEnded = share != nil
    }

    /// Back from the end to the share's last page.
    public mutating func leaveEnd() {
        isEnded = false
    }

    /// Done: the share is read to its last āyah.
    public mutating func finish() {
        markedTo = share?.last ?? markedTo
    }

    /// The share from its first āyah, with nothing of it marked.
    public mutating func readAgain() {
        guard let share else { return }
        markedTo = nil
        isEnded = false
        lookedUp = nil
        jumps = []
        place = share.first
    }
}
