import SwiftUI

/// The first open's end while the Qurʾān is still on its way: nobody enters without it.
struct QuranWaitView: View {
    @Environment(Corpus.self) private var corpus

    var body: some View {
        let wait = corpus.wait
        StepPage(picture: ProgramPicture(named: ProgramPicture.forTheReadersOwn)) { _, _ in
            VStack(alignment: .leading, spacing: 10) {
                Text(title(wait))
                    .stepTitle(.wait)
                Text(line(wait))
                    .foregroundStyle(.white.opacity(0.85))
                if case let .loading(fraction) = wait {
                    ProgressView(value: fraction)
                        .tint(.accentColor)
                        .padding(.vertical, 20)
                        .padding(.top, 10)
                        .padding(.bottom, 30)
                }
            }
        }
        .modifier(StepButton(title: "Try Again", isShown: !wait.isLoading, isEnabled: true) {
            Task { await corpus.fetchQuran(evenIfRecent: true) }
        })
        .environment(\.colorScheme, .dark)
        .onChange(of: wait.isLoading, initial: true) {
            AccessibilityNotification.Announcement(String(localized: title(wait))).post()
        }
    }

    private func title(_ wait: QuranWait) -> LocalizedStringResource {
        switch wait {
        case .loading: "Getting the Qur’an ready"
        case .offline: "No internet connection"
        case .failed: "The Qur’an didn’t finish downloading"
        case .full: "Not Saved"
        }
    }

    private func line(_ wait: QuranWait) -> LocalizedStringResource {
        switch wait {
        case .loading: "This happens once. Wird opens as soon as it’s done."
        case .offline: "Wird needs the internet once, to bring the Qur’an to your phone."
        case .failed: "Try again in a moment."
        case .full: "This iPhone has no space left. Free some, then try again."
        }
    }
}

private extension QuranWait {
    var isLoading: Bool {
        if case .loading = self {
            true
        } else {
            false
        }
    }
}
