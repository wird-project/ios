import SwiftUI
import WirdDomain
import WirdUI

/// A Practice's text as a card: its kind, its words, where they are from.
struct PracticeCard: View {
    let practice: Practice
    let words: PracticeWords
    /// How often it is said, in place of where it is from.
    var said: String?

    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale

    var body: some View {
        let name = if practice.selection.isWholeQuran {
            (text: String(localized: "The Whole Qur’an", locale: locale), isArabic: false)
        } else if words.origin == .note {
            (text: words.lines.first?.text ?? "", isArabic: false)
        } else {
            words.listName(in: locale)
        }
        VStack(alignment: .leading, spacing: 4) {
            Text(kind)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Text.name(name)
                .font(.title2.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, name.text.direction)
            if let line = said ?? source {
                Text(verbatim: line)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if said == nil, let quote = noteBody {
                Text(verbatim: quote)
                    .font(.subheadline)
                    .padding(.leading, 10)
                    .overlay(alignment: .leading) {
                        Capsule().fill(.tint).frame(width: 3)
                    }
                    .padding(.top, 8)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    private var kind: LocalizedStringKey {
        switch practice.selection.corpus {
        case .quran: "kinds.quran"
        case .notes: "Note"
        default: "Dhikr"
        }
    }

    private var noteBody: String? {
        words.origin == .note && words.lines.count > 1 ? words.lines.last?.text : nil
    }

    /// Where the words are from: the hadith that bring a dhikr, a stretch's first and last āyah, the reader's own
    /// Notes.
    private var source: String? {
        if practice.selection.isWholeQuran {
            return String(
                localized: "\(Mushaf.surahs.count) sūrahs · \(Mushaf.juz.count) juzʾ · \(Mushaf.pages.count) pages",
                locale: locale
            )
        }
        switch practice.selection {
        case .note:
            return String(localized: "In My Notes", locale: locale)
        case .dhikr:
            let titles = (corpus.source(of: practice)?.hadith ?? []).map { $0.title(in: locale) }
            return titles.isEmpty ? nil : .facts(titles, in: locale)
        case .quranJuz, .quranJuzRange, .quranHizb, .quranHizbRange, .quranSurahRange:
            return words.passage?.name(in: locale)
        default:
            return nil
        }
    }
}
