import SwiftUI

/// Settings and History at the trailing end of a tab's bar, as Today and the Qurʾān tab have them.
struct PageBar: ToolbarContent {
    let settings: () -> Void
    let history: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("Settings", systemImage: "gearshape", action: settings)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("History", systemImage: "clock", action: history)
        }
    }
}
