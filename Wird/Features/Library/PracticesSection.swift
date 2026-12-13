import SwiftUI
import WirdDomain
import WirdUI

/// A Program's Practices in their order, to change, remove and reorder.
struct PracticesSection: View {
    @Binding var draft: ProgramDraft
    @Binding var isEditing: Bool
    let words: [ContentID: PracticeWords]
    let add: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize
    @AccessibilityFocusState private var focus: ContentID?

    var body: some View {
        Section {
            if draft.practices.isEmpty {
                none
            }
            ForEach(draft.practices) { practice in
                row(practice)
            }
            .onMove { places, place in
                withAnimation { draft.practices.move(fromOffsets: places, toOffset: place) }
            }
            if !isEditing {
                AddPracticeButton(action: add)
            }
        } header: {
            heading
        } footer: {
            footer
        }
    }

    private var none: some View {
        VStack(spacing: 2) {
            Text("No Practices").font(.headline)
            Text("Add the Qur’an, a dhikr or a Note to read in this Program.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }

    private var heading: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        return layout {
            EditorHeading("Practices")
            Spacer(minLength: 0)
            if draft.practices.count > 1 || isEditing {
                Button(isEditing ? "Done" : "Edit") {
                    withAnimation { isEditing.toggle() }
                }
                .buttonStyle(.borderless)
                .font(.body)
                .accessibilityLabel(isEditing ? Text("Done") : Text("\(Text("Edit")), \(Text("Practices"))"))
            }
        }
    }

    private var footer: Text {
        if isEditing {
            return Text("Drag a Practice by its handle to change the order.")
        }
        return switch draft.practices.count {
        case 0: Text("A Program with no Practices opens empty.")
        case 1: Text("Tap a Practice to change it.")
        default: Text("Tap a Practice to change it. Tap Edit to remove or reorder.")
        }
    }

    @ViewBuilder private func row(_ practice: Practice) -> some View {
        let words = words[practice.id] ?? .empty
        if isEditing {
            MovablePracticeRow(draft: $draft, practice: practice, words: words, focus: $focus) { remove(practice) }
        } else {
            NavigationLink {
                PracticeEditor(practice: $draft.practice(practice), words: words) { remove(practice) }
                    .toolbarVisibility(.hidden, for: .tabBar)
            } label: {
                PracticeLabel(practice: practice, words: words)
                    .accessibilityFocused($focus, equals: practice.id)
            }
        }
    }

    private func remove(_ practice: Practice) {
        withAnimation {
            focus = draft.remove(practice.id)
            if draft.practices.count < 2 {
                isEditing = false
            }
        }
    }
}

/// A Practice's name, and what it is under it.
private struct PracticeLabel: View {
    let practice: Practice
    let words: PracticeWords

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let name = words.listName(in: locale)
        VStack(alignment: .leading, spacing: 2) {
            Group {
                if textSize.isAccessibilitySize {
                    Text.name(name)
                } else {
                    FadingLine { Text.name(name) }
                }
            }
            .font(.body)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, name.text.direction)
            Text.detail(line, isLarge: textSize.isAccessibilitySize)
                .font(.subheadline)
                .foregroundStyle(.readableSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    /// «Qur’an · Al-Kahf 18:1–10», «Dhikr · 100 times».
    private var line: String {
        let corpus = practice.selection.corpus
        let passage = corpus == .quran ? (words.passage ?? words.reference)?.withItsNumber(in: locale) : nil
        return .facts([corpus.kind(in: locale), passage, practice.times(in: locale)], in: locale)
    }
}

/// A Practice while the list is edited: its minus, and the handle or the two moves.
private struct MovablePracticeRow: View {
    @Binding var draft: ProgramDraft
    let practice: Practice
    let words: PracticeWords
    let focus: AccessibilityFocusState<ContentID?>.Binding
    let remove: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let name = words.listName(in: locale)
        let label = PracticeLabel(practice: practice, words: words).accessibilityFocused(focus, equals: practice.id)
        let minus = MinusButton(name: name.text, remove: remove)
        Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) {
                    label
                    HStack {
                        minus
                        Spacer()
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(.tertiary)
                            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityActions { moves }
            } else {
                HStack(spacing: 4) {
                    minus.padding(.leading, -8)
                    label
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text.name(name))
    }

    /// Apple's handle, at the smaller sizes, brings its own.
    @ViewBuilder private var moves: some View {
        if let place = draft.practices.firstIndex(where: { $0.id == practice.id }) {
            if place < draft.practices.count - 1 {
                Button("Move Down") { withAnimation { draft.practices.swapAt(place, place + 1) } }
            }
            if place > 0 {
                Button("Move Up") { withAnimation { draft.practices.swapAt(place, place - 1) } }
            }
        }
    }
}
