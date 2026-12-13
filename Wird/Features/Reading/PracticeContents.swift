import SwiftUI
import WirdDomain
import WirdUI

/// Every Practice of the sitting, with how far each has come.
struct PracticeContents: View {
    let opening: ReadingOpening
    let current: Int
    let words: (Practice) -> PracticeWords
    /// Marks it as said, or takes that back.
    let check: (Int) -> Void
    let choose: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var restarting: Int?

    private var practices: [Practice] { opening.practices }

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
                List(practices.indices, id: \.self) { index in
                    row(index)
                        .buttonStyle(.plain)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(spoken(index))
                        .accessibilityAddTraits(index == current ? [.isButton, .isSelected] : .isButton)
                        .accessibilityAction { open(index) }
                        .accessibilityAction(named: Text(finishing(index).title)) { touchRing(index) }
                        .listRowBackground(Color(.secondarySystemBackground))
                }
                .scrollContentBackground(.hidden)
                .contentMargins(.top, 8, for: .scrollContent)
                .onAppear { scroll.scrollTo(current, anchor: .center) }
            }
            .modifier(RestartAlert(isPresented: Binding { restarting != nil } set: {
                if !$0 {
                    restarting = nil
                }
            }, restart: { restarting.map(check) }))
            .navigationTitle("Contents")
            .navigationSubtitle(place)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationBackground(Color(.systemBackground))
    }

    private var place: Text {
        guard let name = opening.program.display(arabicUI: locale.language.languageCode == .arabic) else {
            return Text(verbatim: "")
        }
        return Text(
            "\(Text.name(name)), \((current + 1).written(in: locale)) of \(practices.count.written(in: locale))"
        )
    }

    private func open(_ index: Int) {
        choose(index)
        dismiss()
    }

    private func finishing(_ index: Int) -> Finishing {
        Finishing(practices[index], after: opening.progress(at: index))
    }

    private func touchRing(_ index: Int) {
        if finishing(index) == .restart {
            restarting = index
        } else {
            check(index)
        }
    }

    /// The ring checks it where it stands, and the rest of the row goes to it.
    private func row(_ index: Int) -> some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            HStack {
                Button { touchRing(index) } label: { ring(index).padding(8).contentShape(.rect) }
                    .padding(-8)
                if textSize.isAccessibilitySize {
                    Button { open(index) } label: {
                        position(index).frame(maxWidth: .infinity, alignment: .trailing).contentShape(.rect)
                    }
                }
            }
            Button { open(index) } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        name(index)
                        line(index)
                            .font(.subheadline)
                            .foregroundStyle(
                                index == current ? AnyShapeStyle(.tint) : AnyShapeStyle(.readableSecondary)
                            )
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if !textSize.isAccessibilitySize {
                        position(index)
                    }
                }
                .contentShape(.rect)
            }
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        }
    }

    private func ring(_ index: Int) -> some View {
        let (practice, progress) = (practices[index], opening.progress(at: index))
        return Ring(
            practice.fraction(of: progress), done: Text("Complete"),
            number: practice.counting == .once ? nil : progress.count.written(in: locale), width: 28
        )
    }

    private func position(_ index: Int) -> some View {
        Text(verbatim: (index + 1).written(in: locale)).font(.subheadline).foregroundStyle(.readableSecondary)
            .monospacedDigit()
    }

    private func name(_ index: Int) -> some View {
        Group {
            if textSize.isAccessibilitySize {
                nameText(index)
            } else {
                FadingLine { nameText(index) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.layoutDirection, ownName(index).text.direction)
    }

    private func nameText(_ index: Int) -> Text {
        .name(ownName(index))
    }

    private func ownName(_ index: Int) -> (text: String, isArabic: Bool) {
        words(practices[index]).listName(in: locale)
    }

    /// «3 times», «4 of 10» where it was left, and «You’re here» before either on the one being said.
    private func line(_ index: Int) -> Text {
        let count = count(index)
        guard index == current else { return count ?? Text("Not yet complete") }
        return count.map { Text("You’re here, \($0)") } ?? Text("You’re here")
    }

    private func count(_ index: Int) -> Text? {
        let progress = opening.progress(at: index)
        switch practices[index].counting {
        case .once:
            return index == current ? Text("\(1) times") : Text("Once")
        case .unending:
            return progress.count > 0 ? Text("\(progress.count) times") : nil
        case let .upTo(total), let .past(total):
            guard progress.count > 0, !progress.isCompleted else { return Text("\(total) times") }
            return Text("\(progress.count.written(in: locale)) of \(total.written(in: locale))")
        }
    }

    private func spoken(_ index: Int) -> Text {
        let (practice, progress) = (practices[index], opening.progress(at: index))
        let isPartWay = progress.count > 0 && !progress.isCompleted
        let state = if progress.isCompleted {
            Text("Complete")
        } else if let total = practice.counting.number, isPartWay {
            Text("\(progress.count.written(in: locale)) of \(total.written(in: locale))")
        } else {
            Text("Not yet complete")
        }
        let named = Text("\(state), \(nameText(index))")
        let counted = isPartWay || practice.counting == .unending && progress.count == 0 && index != current
            ? named
            : Text("\(named), \(line(index))")
        let here = isPartWay && index == current ? Text("\(counted), \(Text("You’re here"))") : counted
        return Text("\(here), \((index + 1).written(in: locale)) of \(practices.count.written(in: locale))")
    }
}

#if DEBUG
    #Preview {
        ReadingPreview(said: 2) { opening, models in
            PracticeContents(
                opening: opening, current: 2,
                words: models.words,
                check: { _ in }, choose: { _ in }
            )
        }
    }
#endif
