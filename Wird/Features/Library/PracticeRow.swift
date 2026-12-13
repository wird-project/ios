import SwiftUI
import UIKit
import WirdDomain
import WirdUI

/// The white sheet a Program's list stands on, under its heading. One text stands on it alone, with no heading.
struct WhiteSheet<Rows: View>: View {
    let title: LocalizedStringKey?
    let count: String?
    @ViewBuilder let rows: Rows

    var body: some View {
        VStack(spacing: 0) {
            if let title {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(.headline)
                    Spacer()
                    if let count {
                        Text(verbatim: count)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                .padding(EdgeInsets(top: 22, leading: 16, bottom: 6, trailing: 16))
            }
            rows
        }
        .padding(.top, 18)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity)
        .background(alignment: .top) {
            // The white goes on past the last row, so that a short list never shows the picture under it.
            UnevenRoundedRectangle(topLeadingRadius: Corner.pictureBox, topTrailingRadius: Corner.pictureBox)
                .fill(Color(.systemBackground))
                .padding(.bottom, -1000)
        }
    }
}

/// A Practice on its Program's page, which opens the Program at it.
struct PracticeRow: View {
    let program: ContentID
    let practice: Practice
    let words: PracticeWords
    /// Its place, or `nil` where it stands alone.
    let number: Int?
    let isUpNext: Bool
    let addToProgram: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        NavigationLink(value: LibraryPlace.reading(program, from: practice.id)) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                if let number {
                    Text(verbatim: number.written(in: locale))
                        .font(.body)
                        .foregroundStyle(.readableSecondary)
                        .frame(width: 22, alignment: .leading)
                        .padding(.trailing, 16)
                }
                VStack(alignment: .leading, spacing: 0) {
                    label
                        .padding(.vertical, 12)
                        .padding(.trailing, 16)
                    if number != nil {
                        Divider()
                    }
                }
            }
            .padding(.leading, number == nil ? 32 : 16)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Group {
                add
                copy
            }
            .tint(.primary)
        } preview: {
            PracticePreview(kind: practice.selection.corpus.kind(in: locale), words: words)
        }
        .accessibilityActions {
            copy
            add
        }
    }

    private var label: some View {
        let name = words.listName(in: locale)
        return VStack(alignment: .leading, spacing: 2) {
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
            Text.detail(line, isLarge: false)
                .font(.subheadline)
                .foregroundStyle(.readableSecondary)
        }
    }

    /// «Qur’an», «Dhikr · 100 times», «Dhikr · Up next».
    private var line: String {
        .facts([
            practice.selection.corpus.kind(in: locale), practice.times(in: locale),
            isUpNext ? String(localized: "Up next", locale: locale) : nil,
        ], in: locale)
    }

    private var add: some View {
        Button("Add to a Program…", systemImage: "text.badge.plus", action: addToProgram)
    }

    private var copy: some View {
        Button("Copy", systemImage: "document.on.document") {
            UIPasteboard.general.string = words.plain(in: locale)
        }
    }
}
