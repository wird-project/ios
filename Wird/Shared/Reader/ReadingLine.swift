import SwiftUI

/// Where the Practice being said stands, and how far it scrolls when it is taller than the room.
///
/// The list has one empty screen above and one below. Between them it scrolls only as far as this Practice needs, so a
/// text taller than the screen scrolls first, and a drag past either end moves the whole list under the finger.
nonisolated struct ReadingLine: Equatable {
    /// The room between the top bar and the home indicator.
    let room: CGFloat
    /// What stays free below it, so the next one is seen.
    let glimpse: CGFloat
    /// How far the middle of the screen is above the middle of the room, as the top bar is taller than the home
    /// indicator.
    let rise: CGFloat

    static let underTheBar: CGFloat = 24
    /// What stays free between the end box and the Practice said.
    private static let overTheBox: CGFloat = 16
    /// Between two Practices.
    static let gap: CGFloat = 24

    init(room: CGFloat, glimpse: CGFloat, rise: CGFloat) {
        self.room = room
        self.glimpse = glimpse
        self.rise = rise
    }

    /// `box` is how high the end box stands over the screen's edge, while it does.
    init(in proxy: GeometryProxy, glimpse: CGFloat, box: CGFloat?) {
        self.init(
            room: proxy.size.height,
            glimpse: max(glimpse, box.map { $0 - proxy.safeAreaInsets.bottom + Self.overTheBox } ?? 0),
            rise: (proxy.safeAreaInsets.top - proxy.safeAreaInsets.bottom) / 2
        )
    }

    func top(for height: CGFloat) -> CGFloat {
        max(Self.underTheBar, min((room - height) / 2 - rise, room - glimpse - height))
    }

    func travel(for height: CGFloat) -> CGFloat {
        max(0, top(for: height) + height + glimpse - room)
    }

    /// Where the list is seen while a finger drags it: with the finger for one step each way, then slower, as any list
    /// is at its end.
    func seen(_ offset: CGFloat, travel: CGFloat, reach: Reach) -> CGFloat {
        func held(_ drag: CGFloat) -> CGFloat {
            (1 - 1 / (drag * 0.55 / room + 1)) * room
        }
        if offset > travel + reach.next {
            return travel + reach.next + held(offset - travel - reach.next)
        }
        if offset < -reach.back {
            return -reach.back - held(-reach.back - offset)
        }
        return offset
    }
}

/// How tall a Practice is while it is said, whatever it is now, at the width it was measured.
struct OpenHeight: PreferenceKey {
    static let defaultValue = CGSize.zero

    static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next.height > value.height {
            value = next
        }
    }
}

/// Whether VoiceOver is at the last of the words in the list, or the first; `nil` at any other, or at none.
struct HeardEnd: PreferenceKey {
    static let defaultValue: Bool? = nil

    static func reduce(value: inout Bool?, nextValue: () -> Bool?) {
        value = value ?? nextValue()
    }
}

/// How far the list moves until the Practice before and the one after are open where they are said.
nonisolated struct Reach: Equatable {
    var back: CGFloat = .infinity
    var next: CGFloat = .infinity
}
