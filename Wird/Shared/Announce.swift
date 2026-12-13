import SwiftUI

/// Said by VoiceOver over what it was saying.
@MainActor func announce(_ words: @autoclosure () -> String) {
    guard UIAccessibility.isVoiceOverRunning else { return }
    var words = AttributedString(words())
    words.accessibilitySpeechAnnouncementPriority = .high
    AccessibilityNotification.Announcement(words).post()
}

/// Says where a reading opened, and waits until VoiceOver has said it or gone on to something else.
@MainActor func announcing(_ words: String) async {
    guard UIAccessibility.isVoiceOverRunning else { return }
    announce(words)
    for await _ in NotificationCenter.default.notifications(named: UIAccessibility.announcementDidFinishNotification) {
        break
    }
}

/// What VoiceOver hears of a search that found nothing: the empty page's title, then its line.
func nothingFound(
    _ typed: String, _ line: String.LocalizationValue? = "Check the spelling, or try another word.", in locale: Locale
) -> String {
    let title = String(localized: "No Results for “\(typed)”", locale: locale)
    guard let line else { return title }
    return String(localized: "\(title), \(String(localized: line, locale: locale))", locale: locale)
}

private struct SaysFound: ViewModifier {
    let words: String
    let typed: String

    /// What was said last, which coming back to the page does not say again.
    @State private var said: [String] = []

    func body(content: Content) -> some View {
        content.task(id: [typed, words]) {
            guard !typed.isEmpty else {
                said = []
                return
            }
            guard said != [typed, words], await (try? Task.sleep(for: .seconds(1))) != nil else { return }
            said = [typed, words]
            announce(words)
        }
    }
}

extension View {
    /// Says what a search found once the typing rests: `words` for what is `typed`, or nothing while that is empty.
    func saysFound(_ words: String, typed: String) -> some View {
        modifier(SaysFound(words: words, typed: typed))
    }

    /// A bar that can hold nothing. iOS makes an empty one a stop of VoiceOver's without a name, and a group none.
    func optionalBar(edge: VerticalEdge, @ViewBuilder content: () -> some View) -> some View {
        safeAreaBar(edge: edge) {
            VStack(spacing: 0, content: content).accessibilityElement(children: .contain)
        }
    }

    /// A heading that VoiceOver says before a part of a page that shows none.
    func spokenHeading(_ title: LocalizedStringKey) -> some View {
        overlay(alignment: .top) {
            Color.clear
                .frame(height: 1)
                .accessibilityElement()
                .accessibilityLabel(title)
                .accessibilityAddTraits(.isHeader)
                .accessibilitySortPriority(1)
        }
        .accessibilityElement(children: .contain)
    }
}
