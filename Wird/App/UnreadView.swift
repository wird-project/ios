import SwiftUI

/// In the app's place while what the reader keeps, or the app's own texts, do not open.
struct UnreadView: View {
    let tryAgain: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        StepPage(picture: ProgramPicture(named: ProgramPicture.forTheReadersOwn)) { _, _ in
            VStack(alignment: .leading, spacing: 10) {
                Text("Wird Didn’t Open")
                    .stepTitle(.wait)
                Text("Nothing you keep here was deleted. Try again in a moment.")
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .modifier(StepButton(title: "Try Again", isShown: true, isEnabled: true) {
            tryAgain()
            announce(String(localized: "Wird Didn’t Open"))
        })
        .environment(\.colorScheme, .dark)
        // The phone keeps the file closed until it is first unlocked, and the app can be started before that.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                tryAgain()
            }
        }
    }
}

#if DEBUG
    #Preview {
        UnreadView {}
    }
#endif
