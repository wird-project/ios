import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// Whether a Program comes at set times, and when.
struct WhenSection: View {
    @Binding var draft: ProgramDraft
    let name: String

    @Environment(MyWirdStore.self) private var myWird
    @Environment(PlaceAndTimes.self) private var times
    @Environment(\.locale) private var locale
    @State private var isTurningOff = false

    var body: some View {
        Section {
            Toggle("Comes at Set Times", isOn: Binding { draft.isTimed } set: { isOn in
                if !isOn, hasOwnTime {
                    isTurningOff = true
                } else {
                    draft.isTimed = isOn
                }
            })
            .confirmationDialog("Turn Off Set Times?", isPresented: $isTurningOff, titleVisibility: .visible) {
                Button("Turn Off", role: .destructive) { draft.isTimed = false }
            } message: {
                Text("“\(name)” moves to “When it happens” in My Wird. Your own time and its reminder are removed.")
            }
            TimesLink(draft: $draft)
        } header: {
            EditorHeading("When")
        } footer: {
            if !draft.isTimed {
                Text("It has no set time. Open it whenever you like.")
            } else if !draft.isInMyWird {
                Text("Add it to My Wird and it shows at these times.")
            } else if let next = WhenWords(context: times.context, locale: locale).next(draft.program) {
                Text.detail(next, isLarge: false).foregroundStyle(Color(.label))
            }
        }
    }

    /// Whether turning its times off takes the reader's own hours or its reminder away.
    private var hasOwnTime: Bool {
        draft.isInMyWird && myWird.entries.contains {
            $0.programID == draft.programInMyWird && ($0.time != nil || $0.reminder != nil)
        }
    }
}

/// «Every Friday, from Asr until Maghrib», which opens the When page.
struct TimesLink: View {
    @Binding var draft: ProgramDraft

    @Environment(PlaceAndTimes.self) private var times
    @Environment(\.locale) private var locale

    var body: some View {
        if let schedule = draft.schedule {
            let when = WhenWords(context: times.context, locale: locale)
            NavigationLink {
                WhenPage(
                    schedule: Binding { draft.schedule ?? schedule } set: { draft.schedule = $0 },
                    next: when.next(draft.program),
                    readsInShares: draft.practices.contains { $0.share?.isPaced == true }
                )
                .toolbarVisibility(.hidden, for: .tabBar)
            } label: {
                Text(verbatim: when.rule(draft.program, schedule))
            }
        }
    }
}
