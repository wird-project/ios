import SwiftUI
import WirdDomain
import WirdUI

/// The muṣḥaf searched from inside it, in a sheet: the Sūrahs until something is typed, then what it finds.
struct MushafSearch: View {
    /// The place, and what was typed where an āyah was found by its words.
    let choose: (MushafPlace, String?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var typed = ""
    @FocusState private var isTyping: Bool

    var body: some View {
        let typed = typed.trimmingCharacters(in: .whitespaces)
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    SearchField(typed: $typed, isTyping: $isTyping)
                    if typed.isEmpty {
                        MushafFinds.heading("Sūrahs")
                        MushafSections(list: .surahs) { open($0, typed: nil) }
                    } else {
                        MushafFinds(typed: typed, open: open)
                    }
                }
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("Search the Qur’an")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationBackground(Color(.systemBackground))
        .onAppear { isTyping = true }
        .onChange(of: self.typed) {
            if self.typed.contains("\n") {
                self.typed.removeAll { $0 == "\n" }
                isTyping = false
            }
        }
    }

    private func open(_ place: MushafPlace, typed: String?) {
        choose(place, typed)
        dismiss()
    }
}

/// Search's own field, in the list: the sheet's bar keeps its title, and no Cancel stands beside it.
private struct SearchField: View {
    @Binding var typed: String
    let isTyping: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField("Sūrah, juzʾ, ḥizb, page or word", text: $typed, axis: .vertical)
                // A field that may hold more than one line has no name of its own.
                .accessibilityLabel("Search the Qur’an")
                .lineLimit(1)
                .focused(isTyping)
                .submitLabel(.search)
                .autocorrectionDisabled()
            Button("Clear", systemImage: "xmark.circle.fill") { typed = "" }
                .labelStyle(.iconOnly)
                .foregroundStyle(.tertiary)
                .buttonStyle(.plain)
                .opacity(typed.isEmpty ? 0 : 1)
                .accessibilityHidden(typed.isEmpty)
                .disabled(typed.isEmpty)
        }
        .padding(.leading, 12)
        .padding(.trailing, 16)
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .background(Color(.tertiarySystemFill), in: .capsule)
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }
}

#if DEBUG
    #Preview {
        MushafSearch { _, _ in }.models(.bundledPreview(language: .english))
    }
#endif
