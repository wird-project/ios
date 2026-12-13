import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// «Your wird, the way you read»: a piece of the reading screen that counts, with its settings under it.
struct TrialView: View {
    let next: () -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(NoteStore.self) private var notes
    @Environment(Corpus.self) private var corpus
    @Environment(ProgramPictures.self) private var pictures
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @AppStorage(SettingKey.arabic) private var arabic = true
    @AppStorage(SettingKey.transliteration) private var transliteration = true
    @AppStorage(SettingKey.vibration) private var vibration = Vibration.medium

    @State private var count = 0
    /// Counts the times its text was tried again.
    @State private var tries = 0

    /// Ḥiṣn's first dhikr after the salām, said three times.
    private static let program = ContentID.shipped(2501)
    private static let dhikr = 244
    private static let edges = EdgeInsets(top: 20, leading: 16, bottom: 16, trailing: 16)

    var body: some View {
        let program = library.shippedPrograms.first { $0.id == Self.program }
        let practice = program?.practices.first { $0.selection == .dhikr(dhikrID: Self.dhikr) }
        let picture = program.map { pictures.picture(of: $0) }
        Group {
            if let practice, let picture {
                StepPage(picture: picture, fadeFrom: 60 / 874) { screen, _ in
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your wird, the way you read")
                            .stepTitle(.lines)
                        Text("Tap the text once each time you say it.")
                            .padding(.bottom, 8)
                        box(practice)
                            .id(tries)
                            .frost(Backdrop(picture: picture, colour: nil), on: screen)
                        Text("You can change this while you read.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)
                    }
                }
            }
        }
        .modifier(StepButton(title: "Continue", isEnabled: true, action: next))
        .environment(\.colorScheme, .dark)
        .sensoryFeedback(trigger: count) { _, _ in vibration.impact(.soft, 0.6) }
    }

    private func box(_ practice: Practice) -> some View {
        let words = ShownLines(arabic: arabic, translation: true, transliteration: transliteration)
            .of(corpus.words(of: practice, notes: notes))
        return VStack(spacing: 0) {
            if words.lines.isEmpty {
                UnreadText { tries += 1 }.padding(Self.edges)
            } else {
                counter(practice, words)
            }
            settings
                .background(.black.opacity(0.34))
        }
    }

    private func counter(_ practice: Practice, _ words: PracticeWords) -> some View {
        let goal = practice.goal?.count ?? 1
        let progress = PracticeProgress(count: count, isCompleted: count >= goal)
        let said = Numerals.string(min(count, goal), in: locale)
        return VStack(alignment: .leading, spacing: 12) {
            ForEach(words.lines.enumerated(), id: \.offset) { place, line in
                PracticeLine(line: line, isQuran: false, size: place == words.main ? .largest : .second)
                    .fixedSize(horizontal: false, vertical: true)
            }
            CountLine(practice: practice, progress: progress, hold: RingHold(count: { count += 1 }, complete: {
                count = max(count, goal)
            }))
            .accessibilityHidden(true)
        }
        .readingTextSize()
        .padding(Self.edges)
        .contentShape(.rect)
        .onTapGesture { count += 1 }
        .overlay(alignment: .bottomTrailing) {
            if count == 0 {
                TapHand(moves: !reduceMotion).padding(12).allowsHitTesting(false)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text("\(said) of \(Numerals.string(goal, in: locale))"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { count += 1 }
    }

    private var settings: some View {
        VStack(spacing: 0) {
            ViewThatFits {
                LabeledContent("Text Size") { TextSizeButtons() }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Text Size")
                    TextSizeButtons()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
            }
            .frame(minHeight: 52)
            if corpus.language == .english {
                Divider()
                Toggle("Arabic", isOn: $arabic).frame(minHeight: 58)
                Divider()
                Toggle("Transliteration", isOn: $transliteration).frame(minHeight: 58)
            }
        }
        .padding(.horizontal, 16)
        .tint(.accentColor)
    }
}

/// Where to tap: a hand, rings going out from it, until the first tap.
private struct TapHand: View {
    let moves: Bool

    @State private var isOut = false

    var body: some View {
        ZStack {
            ForEach(0 ..< 2, id: \.self) { ring in
                Circle()
                    .fill(.white.opacity(0.2))
                    .frame(width: 72, height: 72)
                    .animation(.easeOut(duration: 1.6).repeatForever(autoreverses: false).delay(Double(ring) * 0.8)) {
                        $0.scaleEffect(isOut ? 1 : 0.5).opacity(isOut ? 0 : 1)
                    }
            }
            Image(systemName: "hand.tap.fill")
                .font(.title2)
                .foregroundStyle(.white)
        }
        .onAppear { isOut = moves }
        .accessibilityHidden(true)
    }
}
