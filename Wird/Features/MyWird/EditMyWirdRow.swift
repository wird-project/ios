import SwiftUI
import WirdDomain

/// A Program in Edit My Wird: the red minus, its name, and where it goes: to its time and reminder, or to another
/// place.
struct EditMyWirdRow: View {
    let entry: MyWirdEntry
    let detail: Text?
    let place: Int
    let count: Int
    let focus: AccessibilityFocusState<UUID?>.Binding
    /// Opens its time and reminder, where it has a time.
    let open: (() -> Void)?
    let remove: () -> Void
    /// Where the reader puts the group in order.
    let move: ((IndexSet, Int) -> Void)?

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    private var isLarge: Bool { textSize.isAccessibilitySize }

    var body: some View {
        Group {
            if isLarge {
                VStack(alignment: .leading, spacing: 0) {
                    program
                    HStack {
                        minus
                        Spacer()
                        if move != nil {
                            Image(systemName: "line.3.horizontal")
                                .font(.body)
                                .foregroundStyle(.tertiary)
                                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                                .accessibilityHidden(true)
                        }
                    }
                }
            } else {
                HStack(spacing: 4) {
                    minus.padding(.leading, -8)
                    program
                }
            }
        }
        .line(from: place == count - 1 ? nil : isLarge ? 40 : 100)
        .accessibilityElement(children: .contain)
    }

    private var minus: some View {
        MinusButton(name: entry.program.name(in: locale), remove: remove)
    }

    private var program: some View {
        row
            .accessibilityFocused(focus, equals: entry.id)
            .accessibilitySortPriority(1)
            // Apple's handle brings its own, and at the largest sizes it is not there.
            .accessibilityActions {
                if isLarge, let move {
                    if place < count - 1 {
                        Button("Move Down") { move([place], place + 2) }
                    }
                    if place > 0 {
                        Button("Move Up") { move([place], place - 1) }
                    }
                }
            }
    }

    @ViewBuilder private var row: some View {
        let row = ProgramRow(program: entry.program, detail: detail)
        if let open {
            Button(action: open) {
                HStack(spacing: 12) {
                    row.frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(.secondaryLabel))
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        } else {
            row
        }
    }
}

private extension View {
    /// The line under a row, to the sheet's edge. The list's own starts in the wrong place beside a handle in Arabic.
    func line(from start: CGFloat?) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) {
                if let start {
                    Divider()
                        .padding(.leading, start)
                        .padding(.trailing, -100)
                        .offset(y: 8)
                }
            }
    }
}
