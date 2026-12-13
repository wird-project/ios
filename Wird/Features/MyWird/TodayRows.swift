import SwiftUI
import WirdDomain

/// Why Today has no prayer times, and the way to them.
struct NoPlaceWords: View {
    let location: LocationProvider

    @Environment(\.openURL) private var openURL

    var body: some View {
        if location.authorization == .authorized {
            EmptyWords(title: "Location Not Found", line: "Wird will try again the next time you open it.")
        } else {
            EmptyWords(title: "Location Is Off", line: "Turn on location to see today’s prayer times.") {
                Button(location.wayOut) { location.turnOn(openURL) }
            }
        }
    }
}

/// «Monday 5 Rajab», small, above what comes on that day.
struct DateLine: View {
    let day: HijriDay

    var body: some View {
        Text(verbatim: day.weekdayAndDate)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .accessibilityLabel(Text(verbatim: day.weekdayAndDate))
    }
}

/// Rows in one grey box on the plain page. A `List` would lift a whole row of cards on a touch and hold.
struct RowBox<Rows: View>: View {
    @ViewBuilder let rows: Rows

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: rows) { rows in
                ForEach(rows) { row in
                    if row.id != rows.first?.id {
                        Divider().padding(.leading, textSize.isAccessibilitySize ? 16 : 76)
                    }
                    row
                }
            }
        }
        .padding(.vertical, 4)
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: Corner.card))
        .padding(.horizontal, 16)
    }
}

extension View {
    func boxRow() -> some View {
        padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(Color(.secondarySystemBackground))
            .contentShape(.rect)
    }
}
