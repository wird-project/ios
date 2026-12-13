import SwiftUI
import WirdDomain
import WirdStore

/// Time and Reminder over Today or a Program's page.
struct TimeAndReminderSheet: View {
    let entry: MyWirdEntry
    var programPage: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            EntryTimeAndReminder(entry: entry, programPage: programPage.map { page in { dismiss(); page() } })
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
    }
}

/// An entry's Time and Reminder, where every change is kept at once. Two of them can be open on one entry, so each
/// shows it as it is kept by now.
struct EntryTimeAndReminder: View {
    /// As it was when this page opened, for the moment in which it leaves My Wird.
    let entry: MyWirdEntry
    var programPage: (() -> Void)?

    @Environment(MyWirdStore.self) private var myWird
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        TimeAndReminderView(whole: kept, programPage: programPage) {
            dismiss()
            myWird.remove(entry, saidIn: locale)
        }
    }

    private var kept: Binding<MyWirdEntry> {
        Binding { myWird.programs.first { $0.id == entry.id } ?? entry } set: {
            myWird.keepTimeAndReminder(of: [$0])
        }
    }
}

#if DEBUG
    #Preview("Each day") {
        TimeAndReminderPreview(program: 2701)
    }

    #Preview("No place, at the largest text") {
        TimeAndReminderPreview(program: 2701, place: nil).dynamicTypeSize(.accessibility5)
    }

    private struct TimeAndReminderPreview: View {
        let program: Int
        var place: Coordinate? = AppModels.previewCoordinate

        var body: some View {
            let models = AppModels.withMyWird([program], at: place)
            if let entry = models.stores.myWird.programs.first {
                TimeAndReminderSheet(entry: entry).models(models)
            }
        }
    }
#endif
