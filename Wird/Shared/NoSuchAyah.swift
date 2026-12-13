import SwiftUI
import WirdDomain

/// Said where a sūrah has fewer āyāt than the number asked.
struct NoSuchAyah: View {
    let asked: QuranSearch.Asked

    @Environment(\.locale) private var locale

    var body: some View {
        let (surah, name) = (asked.surah, asked.surah.surah.name(in: locale))
        EmptyWords(
            title: "No Āyah \(surah.id.written(in: locale)):\(asked.ayah.written(in: locale)) in \(name)",
            line: "\(name) has \(surah.surah.ayahCount) āyāt."
        )
        .accessibilityElement(children: .combine)
    }
}
