import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// The first open: its steps, and what was chosen in them, kept at the end and not before.
struct FirstOpenView: View {
    @Binding var step: FirstOpenStep

    @Environment(LibraryStore.self) private var library
    @Environment(MyWirdStore.self) private var myWird
    @Environment(Corpus.self) private var corpus
    @Environment(Reminders.self) private var reminders
    @Environment(PlaceAndTimes.self) private var times
    @Environment(\.locale) private var locale

    @AppStorage(SettingKey.firstOpenChoices) private var kept: Data?
    @State private var isFinishing = false
    @State private var isSearching = false
    @AccessibilityFocusState private var focus: FirstOpenStep?

    /// A step has moved in, or Continue has shown that it goes on.
    private static let stepMoves = Duration.milliseconds(700)

    private var choices: FirstOpenChoices { FirstOpenChoices(kept) }

    private var keptChoices: Binding<FirstOpenChoices> {
        Binding { choices } set: { kept = $0.kept }
    }

    private var opensNow: Bool { corpus.hasQuran || QuranWait.isPassedOver }

    var body: some View {
        NavigationStack(path: path) {
            VerseView { step = .wird }
                .navigationDestination(for: FirstOpenStep.self) { page($0) }
        }
        .overlay(alignment: .top) {
            StepLines(step: step, earlier: earlier, isSearching: isSearching, goBack: goBack)
                .accessibilitySortPriority(1)
        }
        .accessibilityElement(children: .contain)
        .preferredColorScheme(step == .choose ? nil : .dark)
        .environment(\.isFinishing, isFinishing)
        .environment(\.stepFocus, $focus)
        .task(id: step) {
            try? await Task.sleep(for: Self.stepMoves)
            focus = step
        }
        .onChange(of: times.location.authorization) { _, answer in
            if step == .remind, answer == .denied {
                finish()
            }
        }
        .onChange(of: step == .wait && opensNow, initial: true) { _, isReady in
            if isReady {
                finish()
            }
        }
    }

    @ViewBuilder private func page(_ shown: FirstOpenStep) -> some View {
        switch shown {
        case .wird:
            WirdWordView { step = .choose }
        case .choose:
            ChooseView(choices: keptChoices, isSearching: $isSearching) { step = .lines }
        case .lines:
            TrialView { goOn(to: choices.isEmpty ? nil : .place) }
        case .place:
            PlaceView { answer in
                goOn(to: answer == .authorized && choices.isTimed(among: library.programs) ? .remind : nil)
            }
        case .remind:
            RemindView(choices: keptChoices, programs: choices.timed(among: library.programs), next: askAndFinish)
        default:
            QuranWaitView()
        }
    }

    // MARK: - The steps

    private var earlier: [FirstOpenStep] {
        step.earlier(
            choosing: !choices.isEmpty,
            reminding: choices.isTimed(among: library.programs) && times.location.authorization == .authorized
        )
    }

    private var path: Binding<[FirstOpenStep]> {
        Binding {
            step == .welcome ? [] : earlier.dropFirst() + [step]
        } set: { goBack(to: $0.last ?? .welcome) }
    }

    private func goBack(to earlier: FirstOpenStep) {
        if !isFinishing {
            step = earlier
        }
    }

    private func goOn(to next: FirstOpenStep?) {
        if let next {
            step = next
        } else {
            finish()
        }
    }

    private func askAndFinish() {
        Task {
            if choices.reminds(among: library.programs) {
                await reminders.permission.askOnce()
            }
            finish()
        }
    }

    /// Nobody enters without the Qurʾān, but in a Debug build made without it. Continue turns to a spinner for a
    /// moment, then My Wird. Nothing is kept before the moment is over: the app closed during it, or on the wait, comes
    /// back to the step with nothing added.
    private func finish() {
        guard step != .done, !isFinishing else { return }
        guard opensNow else {
            step = .wait
            return
        }
        isFinishing = true
        Task {
            if step != .wait {
                try? await Task.sleep(for: Self.stepMoves)
            }
            await reminders.permission.refresh()
            choices.keep(
                in: library, and: myWird,
                reminding: reminders.permission.state == .allowed && times.location.authorization != .denied,
                locale: locale
            )
            step = .done
        }
    }
}

#if DEBUG
    #Preview("Welcome") {
        FirstOpenView(step: .constant(.welcome)).models(.bundledPreview(language: .english))
    }

    #Preview("Choosing") {
        FirstOpenView(step: .constant(.choose)).models(.bundledPreview(language: .english))
    }

    #Preview("Reminders") {
        FirstOpenView(step: .constant(.remind)).models(.bundledPreview(language: .english))
    }
#endif
