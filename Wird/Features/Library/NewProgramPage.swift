import SwiftUI
import WirdDomain
import WirdStore

/// The three ways to make a Program, each a card with what it is and what readers make with it.
struct NewProgramPage: View {
    /// Where the Program is kept; from My Wird none, and it goes to the reader's first Collection.
    let collection: ContentID?
    /// Takes this page and its steps away and opens the new Program, so Back goes where the making began.
    let made: (ContentID) -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale
    @State private var editing: ProgramDraft?
    @State private var isOneDhikr = false
    @State private var isReading = false

    var body: some View {
        List {
            Text("Choose what to add")
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
            choice(
                "A Qur’an Reading", line: "All of it or a part, read whole each time or a share at a time.",
                examples: ["The whole Qur’an in Ramadan", "A juzʾ a day"]
            ) {
                Image("QuranTab").resizable().renderingMode(.template).scaledToFit().frame(width: 33, height: 33)
            } choose: {
                isReading = true
            }
            choice(
                "One Dhikr or Duʿāʾ", line: "A single text, said once or counted.",
                examples: ["Seeking forgiveness, 100 a day", "Blessings on the Prophet, on Friday", "A duʿāʾ for rain"]
            ) {
                Image(systemName: "text.quote").font(.system(size: 24))
            } choose: {
                isOneDhikr = true
            }
            Section {
                card(
                    "Several Adhkar", line: "Āyāt, adhkar and your own Notes, one after the other, in your order.",
                    examples: ["A journey", "Āyat al-Kursī and the last three sūrahs"]
                ) {
                    Image(systemName: "list.bullet").font(.system(size: 24))
                } choose: {
                    editing = ProgramDraft(in: collection ?? library.ownCollections.first?.id)
                }
            } footer: {
                Text("program.collection \(library.collectionName(collection, in: locale))")
            }
        }
        .listSectionSpacing(12)
        .contentMargins(.top, 0, for: .scrollContent)
        .navigationTitle("New Program")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $editing) { ProgramEditor($0, saved: made) }
        .navigationDestination(isPresented: $isOneDhikr) {
            AddPractice(program: "", held: [], add: { _ in })
                .environment(\.making, Making(isReading: false, collection: collection, make: make))
                .toolbarVisibility(.hidden, for: .tabBar)
        }
        .navigationDestination(isPresented: $isReading) {
            QuranList(held: [], add: { _ in })
                .environment(\.making, Making(isReading: true, collection: collection, make: make))
                .toolbarVisibility(.hidden, for: .tabBar)
        }
    }

    /// The steps close and the new Program's page opens.
    private func make(_ draft: ProgramDraft) {
        guard let id = library.keep(draft, in: locale) else { return }
        reminders.askToRemind(of: id)
        made(id)
    }

    private func choice(
        _ title: LocalizedStringKey, line: LocalizedStringKey, examples: [LocalizedStringKey],
        @ViewBuilder sign: () -> some View, choose: @escaping () -> Void
    ) -> some View {
        Section { card(title, line: line, examples: examples, sign: sign, choose: choose) }
    }

    private func card(
        _ title: LocalizedStringKey, line: LocalizedStringKey, examples: [LocalizedStringKey],
        @ViewBuilder sign: () -> some View, choose: @escaping () -> Void
    ) -> some View {
        Button(action: choose) {
            ChoiceCard(title: title, line: line, examples: examples, sign: sign)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .listRowInsets(.all, 16)
    }
}

/// One way to make a Program: its sign, what it is, and what readers make with it.
private struct ChoiceCard<Sign: View>: View {
    let title: LocalizedStringKey
    let line: LocalizedStringKey
    let examples: [LocalizedStringKey]
    @ViewBuilder let sign: Sign

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if textSize.isAccessibilitySize {
                HStack {
                    tile
                    Spacer()
                    chevron
                }
                words
            } else {
                HStack(spacing: 14) {
                    tile
                    words
                    chevron
                }
            }
            Flow {
                ForEach(examples.indices, id: \.self) { example(examples[$0]) }
            }
        }
        .foregroundStyle(Color(.label))
        .contentShape(.rect)
    }

    private var tile: some View {
        sign
            .foregroundStyle(.tint)
            .frame(width: 52, height: 52)
            .background(Color.accentColor.opacity(0.12), in: .rect(cornerRadius: Corner.tile))
            .accessibilityHidden(true)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.title3.weight(.semibold))
            Text(line).font(.subheadline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var chevron: some View {
        Image(systemName: "chevron.forward")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.tertiary)
            .accessibilityHidden(true)
    }

    private func example(_ words: LocalizedStringKey) -> some View {
        Text(words)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Color(.tertiarySystemFill),
                in: textSize.isAccessibilitySize ? AnyShape(.rect(cornerRadius: Corner.tile)) : AnyShape(.capsule)
            )
    }
}

#if DEBUG
    #Preview {
        NavigationStack { NewProgramPage(collection: nil) { _ in } }.models(.withNotes())
    }
#endif
