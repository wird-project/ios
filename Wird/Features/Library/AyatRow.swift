import SwiftUI
import WirdDomain
import WirdUI

/// A sūrah, or some of its āyāt, by its first and last. A number the sūrah does not hold is not kept, and the field
/// shows the kept one once the reader leaves it.
struct AyatRow: View {
    /// Whether what is typed is what is kept.
    enum Typed: Equatable {
        case kept
        /// A number past the sūrah's last.
        case past(SurahReference)
        /// Nothing yet, or a first after the last.
        case unfinished
    }

    @Binding var practice: Practice
    @Binding var typed: Typed
    /// Asked for on adding: the fields open empty, the first one ready to type in.
    var startsEmpty = false

    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale
    @State private var first = ""
    @State private var last = ""
    @State private var isKept = false
    @FocusState private var focus: Field?

    private enum Field { case first, last }

    var body: some View {
        HStack(spacing: 8) {
            Text("Āyāt").accessibilityHidden(true)
            Spacer()
            field($first, .first, "Āyāt, from", prompt: "From")
            if !first.isEmpty || !last.isEmpty {
                Text("to").foregroundStyle(.secondary).accessibilityHidden(true)
            }
            field($last, .last, "Āyāt, to", prompt: "ayat.to-placeholder")
        }
        .onAppear {
            guard first.isEmpty, last.isEmpty else { return }
            if startsEmpty {
                typed = .unfinished
                focus = .first
            } else {
                isKept = true
                showAyat()
            }
        }
        .onChange(of: focus) {
            if focus == nil {
                typed = isKept ? .kept : .unfinished
                showAyat()
            }
        }
        .onChange(of: first) { keep() }
        .onChange(of: last) { keep() }
    }

    private func field(
        _ text: Binding<String>,
        _ field: Field,
        _ name: LocalizedStringKey,
        prompt: LocalizedStringKey
    ) -> some View {
        ZStack {
            Text(verbatim: "000")
            Text(prompt)
        }
        .hidden()
        .padding(.vertical, 7)
        .padding(.horizontal, 8)
        .frame(minWidth: 56)
        .overlay {
            TextField(text: text, prompt: Text(prompt)) { Text(name) }
                .keyboardType(.numberPad)
                .focused($focus, equals: field)
                .multilineTextAlignment(.center)
                .accessibilityLabel(Text(name))
        }
        .background(.fill.tertiary, in: .rect(cornerRadius: Corner.picture))
        .contentShape(.rect)
        .onTapGesture { focus = field }
    }

    private var surah: SurahReference? {
        practice.selection.surahID.flatMap { id in corpus.parts.surahs.first { $0.id == id }?.surah }
    }

    private func showAyat() {
        guard isKept, let surah, let ayat = practice.selection.ayat(of: surah) else { return }
        first = Numerals.string(ayat.lowerBound, in: locale)
        last = Numerals.string(ayat.upperBound, in: locale)
    }

    private func keep() {
        guard focus != nil, let surah else { return }
        if [first, last].contains(where: { (Numerals.value($0) ?? 0) > surah.ayahCount }) {
            typed = .past(surah)
            return
        }
        guard let from = Numerals.value(first), let until = Numerals.value(last), from <= until,
              let selection = Selection.ayat(from ... until, of: surah)
        else {
            typed = .unfinished
            return
        }
        typed = .kept
        isKept = true
        if selection != practice.selection {
            practice.selection = selection
        }
    }
}

/// Said under the card while a number past the sūrah's last is typed, and said aloud as it shows: in the label's
/// colour, never red.
struct PastTheSurah: View {
    let surah: SurahReference

    @Environment(\.locale) private var locale

    var body: some View {
        Label {
            Text(line)
        } icon: {
            Image(systemName: "exclamationmark.circle").fontWeight(.semibold)
        }
        .font(.subheadline)
        .foregroundStyle(Color(.label))
        .onAppear {
            AccessibilityNotification.Announcement(line).post()
        }
    }

    private var line: String {
        String(
            localized: "\(surah.name(in: locale)) has \(surah.ayahCount) āyāt. Enter \(surah.ayahCount) or less.",
            locale: locale
        )
    }
}
