import SwiftUI
import WirdDomain
import WirdUI

/// One āyah with its translation, and the āyāt of its sūrah before and after it.
struct VerseSheet: View {
    @State var ayahID: Int
    @State private var verse: Verse?
    @State private var didNotOpen = false

    @Environment(Corpus.self) private var corpus
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    private struct Verse {
        let reference: AyahReference
        let arabic: String
        let translation: QuranTranslation?
        let before: AyahReference?
        let after: AyahReference?
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if let verse {
                    VStack(alignment: .leading, spacing: 12) {
                        pager(verse)
                        words(of: verse)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 34)
                } else if didNotOpen {
                    UnreadText(tryAgain: read).padding(20)
                }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 30).onEnded { drag in
                    guard abs(drag.translation.width) > 2 * abs(drag.translation.height) else { return }
                    step(to: drag.translation.width < 0 ? verse?.after : verse?.before)
                }
            )
            .navigationTitle(verse.map { Text(verbatim: $0.reference.surah.name(in: locale)) } ?? Text("The Qur’an"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .onChange(of: ayahID, initial: true) { read() }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(.systemBackground))
    }

    private func pager(_ verse: Verse) -> some View {
        let ayah = verse.reference.ayahInSurah.written(in: locale)
        let count = verse.reference.surah.ayahCount.written(in: locale)
        return HStack {
            PagerButton(title: "Previous", symbol: "chevron.backward", ayah: verse.before) { ayahID = $0 }
            Text("Āyah \(ayah) of \(count)")
                .font(.subheadline)
                .foregroundStyle(.readableSecondary)
                .frame(maxWidth: .infinity)
            PagerButton(title: "Next", symbol: "chevron.forward", ayah: verse.after) { ayahID = $0 }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    @ViewBuilder private func words(of verse: Verse) -> some View {
        Text(ArabicText.languageTagged(verse.arabic))
            .font(QuranFace.font(20, relativeTo: .title))
            .lineHeight(.multiple(factor: 1.8))
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .rightToLeft)
        if let translation = verse.translation {
            Divider()
            Text(verbatim: translation.attribution)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.readableSecondary)
            Text(verbatim: translation.lines.joined(separator: QuranTranslation.separator))
        }
    }

    private func read() {
        verse = corpus.read("Āyah \(ayahID)") { reader in
            guard let reference = try reader.ayahReference(ayahID: ayahID) else { return nil }
            let surah = try reader.ayahReferences(inSurah: reference.surah.id)
            let place = reference.ayahInSurah - 1
            return try Verse(
                reference: reference,
                arabic: reader.quranSpan(for: .quranAyah(ayahID: ayahID)).displayText,
                translation: reader.quranTranslation(for: .quranAyah(ayahID: ayahID)),
                before: place > 0 ? surah[place - 1] : nil,
                after: place + 1 < surah.count ? surah[place + 1] : nil
            )
        }
        didNotOpen = verse == nil
    }

    private func step(to ayah: AyahReference?) {
        guard let ayah else { return }
        ayahID = ayah.id
    }
}

private struct PagerButton: View {
    let title: LocalizedStringResource
    let symbol: String
    let ayah: AyahReference?
    let turn: (Int) -> Void

    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .subheadline) private var width: CGFloat = 34

    var body: some View {
        Button { ayah.map { turn($0.id) } } label: {
            Image(systemName: symbol)
                .font(.subheadline)
                .foregroundStyle(ayah == nil ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.tint))
                .frame(width: width, height: width)
                .background(Color(.tertiarySystemFill), in: .circle)
                .padding(reach)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .padding(-reach)
        .disabled(ayah == nil)
        .accessibilityLabel(Text(title))
        .accessibilityValue(
            ayah.map { Text("Āyah \(Numerals.string($0.ayahInSurah, in: locale))") } ?? Text(verbatim: "")
        )
    }

    /// What the touch area has around the circle, to be 44 wide.
    private var reach: CGFloat { max(0, (44 - width) / 2) }
}

#if DEBUG
    #Preview {
        Color.clear.sheet(isPresented: .constant(true)) { VerseSheet(ayahID: 2255) }
            .models(.bundledPreview(language: .english))
    }
#endif
