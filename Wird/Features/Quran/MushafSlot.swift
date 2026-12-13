import SwiftUI
import WirdDomain

/// A page read from the corpus when it is about to be seen. One that cannot be read or drawn whole says so, and shows
/// nothing of it: a page of the Qurʾān with lines left out would look like a page.
struct MushafSlot: View {
    let number: Int
    let marks: MushafMarks
    let touch: (AyahText?) -> Void
    let act: (AyahAct, AyahText) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(MushafFace.self) private var faces
    @State private var page: MushafPage?
    @State private var laid = LaidPage()
    @State private var didNotOpen = false
    /// Counts the times it was tried again, which draws it anew.
    @State private var tries = 0

    var body: some View {
        ZStack {
            if let page {
                GeometryReader { geometry in
                    let layout = laid.out(page, in: geometry.size, faces: faces)
                    if layout.isWhole {
                        MushafPageView(page: page, layout: layout, marks: marks, touch: touch, act: act)
                    } else {
                        unread
                    }
                }
                .id(tries)
            } else if didNotOpen {
                unread
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            if page == nil {
                read()
            }
        }
    }

    private var unread: some View {
        UnreadText {
            tries += 1
            read()
        }
        .padding(24)
        .frame(maxHeight: .infinity)
    }

    private func read() {
        page = corpus.page(number)
        didNotOpen = page == nil
    }
}

/// Its acts are left out, so a page is set once and not with every change of the bars.
extension MushafSlot: Equatable {
    static func == (one: Self, other: Self) -> Bool {
        one.number == other.number && one.marks == other.marks
    }
}

/// A page as it was laid out, for as long as its size is the same: a mark that moves lays nothing out again, and only
/// the āyāt it touches are drawn again.
private final class LaidPage {
    private var size = CGSize.zero
    private var layout: MushafLayout?

    func out(_ page: MushafPage, in size: CGSize, faces: MushafFace) -> MushafLayout {
        if let layout, self.size == size {
            return layout
        }
        let layout = MushafLayout(page, in: size, margin: 16, faces: faces)
        self.size = size
        self.layout = layout.isWhole ? layout : nil
        return layout
    }
}
