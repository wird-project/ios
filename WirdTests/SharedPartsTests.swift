import SwiftUI
import Testing
@testable import Wird

/// The parts of `Shared/` that lay words out or take them away.
@MainActor
struct SharedPartsTests {
    /// The size a view takes of what it is given.
    private func size(_ view: some View, in width: CGFloat) -> CGSize {
        UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: .infinity))
    }

    @Test func capsulesWrapOntoTheNextLineEightApart() {
        let row = Flow { ForEach(0 ..< 4, id: \.self) { _ in Color.red.frame(width: 50, height: 20) } }
        #expect(size(row, in: 224).height == 20, "four of 50 and three gaps fill it")
        #expect(size(row, in: 223).height == 48)
        #expect(size(row, in: 60).height == 104, "four rows of 20, 8 apart")
    }

    @Test func aLongLineKeepsToItsPlaceAndAShortOneTakesNoMoreThanItNeeds() {
        let words = { (count: Int) in
            FadingLine { Text(verbatim: String(repeating: "word ", count: count)) }.font(.body)
        }
        let short = size(words(1), in: 200), long = size(words(60), in: 200)
        #expect(short.width < 100)
        #expect(long.width <= 200)
        #expect(long.height == short.height, "it wrapped")
    }
}

extension OnScreen {
    @MainActor
    struct NoticeTests {
        @Test func aNoticeGoesAwayByItselfAndANewOneHasItsOwnTime() async throws {
            let shown = ShownNotice()
            try await Screen.show(NoticePage(shown: shown), in: .preview()) { _ in
                shown.notice = Notice(text: "First", symbol: "checkmark", seconds: 60)
                try await Task.sleep(for: .milliseconds(200))
                #expect(shown.notice?.text == "First")
                shown.notice = Notice(text: "Second", symbol: "checkmark", seconds: 0.1)
                #expect(try await comes { shown.notice == nil })
            }
        }
    }
}

@Observable private final class ShownNotice {
    var notice: Notice?
}

private struct NoticePage: View {
    @Bindable var shown: ShownNotice

    var body: some View {
        Color.clear.notice($shown.notice, above: 0)
    }
}
