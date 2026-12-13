import SwiftUI
import WirdDomain
import WirdStore

/// What stands at the end of a sitting: a Practice left earlier, what else is open now, and the way out.
struct EndBox: View {
    let programID: ContentID
    let isOnPicture: Bool
    let isSaid: Bool
    let unfinished: UnfinishedPractice?
    var finish: (UnfinishedPractice) -> Void = { _ in }
    let open: (MyWirdEntry) -> Void
    let readAgain: () -> Void
    let leave: () -> Void

    @Environment(Openings.self) private var openings
    @Environment(SittingStore.self) private var sittings
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.groundColour) private var colour
    @Environment(\.showToday) private var showToday
    /// What else is open now, as it was when the end came or something was said since.
    @State private var others: [ProgramCard] = []

    var body: some View {
        VStack(spacing: 16) {
            if let unfinished {
                row(unfinished)
            }
            if !textSize.isAccessibilitySize {
                next
            }
            HStack(spacing: 12) {
                if isSaid {
                    if !textSize.isAccessibilitySize {
                        Button(action: readAgain) { quiet(Text("Read Again")) }
                            .buttonStyle(.bordered)
                            .tint(quietTint)
                    }
                    Button(action: leave) {
                        Text("Done")
                            .foregroundStyle(Color(.systemBackground))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button(action: leave) { quiet(Text("Later")) }
                        .buttonStyle(.bordered)
                        .tint(quietTint)
                }
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(ground, in: .rect(cornerRadius: Corner.pictureBox))
        .overlay {
            if contrast == .increased {
                RoundedRectangle(cornerRadius: Corner.pictureBox).strokeBorder(.primary, lineWidth: 1)
            }
        }
        .accessibilityElement(children: .contain)
        .onChange(of: sittings.revision, initial: true) { others = openings.openNow(besides: programID) }
    }

    private var ground: Color {
        if let colour {
            return colour.box
        }
        return isOnPicture && !reduceTransparency && contrast != .increased
            ? .black.opacity(0.4)
            : Color(.secondarySystemBackground)
    }

    private var quietTint: Color { isOnPicture ? .primary : .gray }

    private func quiet(_ label: Text) -> some View {
        label.foregroundStyle(colour?.text ?? .primary).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var detailStyle: AnyShapeStyle {
        if contrast == .increased {
            return AnyShapeStyle(.primary)
        }
        return isOnPicture || colour != nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary.opacity(0.7))
    }

    private func row(_ unfinished: UnfinishedPractice) -> some View {
        Button { finish(unfinished) } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: unfinished.title).font(.headline)
                    unfinished.detail?
                        .font(.footnote)
                        .foregroundStyle(detailStyle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !textSize.isAccessibilitySize {
                    Ring(unfinished.share, done: Text("Complete"), width: 20).accessibilityHidden(true)
                }
            }
            .padding(16)
            .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: Corner.card))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var next: some View {
        if let first = others.first {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(others.count > 1 ? "Open now" : "Next")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(colour?.small ?? .primary)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    if others.count > 1 {
                        Button("See All") {
                            leave()
                            showToday()
                        }
                        .font(.subheadline)
                        .buttonStyle(.borderless)
                    }
                }
                Button { open(first.entry) } label: {
                    WideCard(
                        program: first.program, detail: detail(of: first), share: first.share, done: Text("Complete")
                    )
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func detail(of card: ProgramCard) -> Text {
        card.said == .notBegun && !card.program.readsTheQuran
            ? Text("Begin · \(card.program.practices.count) Practices")
            : Text(verbatim: openings.line(card, in: locale))
    }
}

/// Brings the Today tab forward. There is only one, so it never counts as changed.
struct ShowTodayAction: Equatable {
    var action: () -> Void = {}

    func callAsFunction() {
        action()
    }

    static func == (_: Self, _: Self) -> Bool {
        true
    }
}

extension EnvironmentValues {
    @Entry var showToday = ShowTodayAction()
}

#if DEBUG
    #Preview("All said", traits: .english) {
        EndBox(
            programID: Program.sample.id, isOnPicture: false, isSaid: true, unfinished: nil,
            open: { _ in }, readAgain: {}, leave: {}
        )
        .padding()
    }

    #Preview("Largest text", traits: .largest) {
        EndBox(
            programID: Program.sample.id, isOnPicture: false, isSaid: true, unfinished: nil,
            open: { _ in }, readAgain: {}, leave: {}
        )
        .padding()
    }
#endif
