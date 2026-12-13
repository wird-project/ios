import SwiftUI
import WirdDomain

/// Read, Continue where a sitting is begun, or «Read · Juzʾ 12», which opens that share in the muṣḥaf.
struct ReadButton: View {
    let program: Program
    let entry: MyWirdEntry?
    let said: Said
    /// The share it opens, where the Program is read in shares.
    let share: String?
    @Binding var newPeriod: NewPeriodQuestion?
    let openShare: () -> Void

    @Environment(Openings.self) private var openings
    @Environment(\.locale) private var locale

    var body: some View {
        Group {
            if let share {
                Button(action: openShare) {
                    Label {
                        Text.detail(String(localized: "Read · \(share)", locale: locale), isLarge: false)
                    } icon: {
                        Image(systemName: "book.fill")
                    }
                    .frame(maxWidth: .infinity)
                }
                .contextMenu { markAsRead }
                .accessibilityActions { markAsRead }
            } else {
                NavigationLink(value: LibraryPlace.reading(program.id, from: nil)) {
                    label.frame(maxWidth: .infinity)
                }
            }
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    @ViewBuilder private var label: some View {
        if case let .begun(_, next, total) = said {
            Label {
                Text("Continue · \(next.written(in: locale)) of \(total.written(in: locale))")
                    .accessibilityLabel(
                        Text("Continue, \(next.written(in: locale)) of \(total.written(in: locale))")
                    )
            } icon: {
                Image(systemName: "book.fill")
            }
        } else {
            Label("Read", systemImage: "book.fill")
        }
    }

    @ViewBuilder private var markAsRead: some View {
        if openings.canMarkAsRead(program, as: entry) {
            Button("Mark as Read", systemImage: "checkmark.circle") {
                newPeriod = openings.markAsRead(program, as: entry, in: locale)
            }
        }
    }
}
