import SwiftUI
import WirdDomain

/// «Your Own Time», and the hours it opens with.
struct OwnTimeSection: View {
    @Binding var entry: Entry
    let program: Program
    /// The day it next comes.
    let next: HijriDay

    @Environment(\.locale) private var locale

    var body: some View {
        Section {
            Toggle("Your Own Time", isOn: hasOwnTime.animation())
            if let hours = entry.time {
                HoursRows(
                    hours: Binding { hours } set: { entry.time = $0 },
                    keepsToItsDay: program.schedule?.selectsDays == true
                )
            }
        } header: {
            Text.timeHeading("Time of Day")
        } footer: {
            Text(verbatim: TimeWords(locale).limits(program, isOwn: entry.time != nil, next: next))
        }
    }

    private var hasOwnTime: Binding<Bool> {
        Binding { entry.time != nil } set: { isOn in
            entry.time = isOn ? program.schedule?.hours : nil
        }
    }
}
