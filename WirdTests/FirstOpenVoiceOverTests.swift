import SwiftUI
import Testing
@testable import Wird
import WirdDomain

extension OnScreen {
    /// What VoiceOver stops at in the first open: the lines before the title, a button where there is a step to go back
    /// to.
    @MainActor
    struct FirstOpenVoiceOverTests {
        @Test(.needsQuran) func theLinesComeFirstAndEachStepIsSaidInItsOrder() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let steps: [(FirstOpenStep, [String])] = [
                (
                    .welcome,
                    [
                        "Step 1 of 6",
                        "-",
                        "Unquestionably, by the remembrance of Allāh hearts are assured., Ar-Ra'd 13:28",
                        "Continue [b]",
                    ]
                ),
                (.wird, [
                    "Step 2 of 6 [b]", "A wird is the portion you keep [h]",
                    """
                    In Arabic, a wird is the remembrance and Qur’an a person sets for themselves and keeps \
                    to, even if it is little.
                    """,
                    "When you continue, Wird downloads the Qur’an, about 12\u{A0}MB, so you can read it offline.",
                    "By continuing, you agree to the Terms of Use.",
                    "Continue [b]",
                ]),
                (.choose, [
                    "Step 3 of 6 [b]", "Choose your wird [h]", "Change it whenever you like.", "Search Programs",
                    "Qur’an reading, Any time of the day [b]",
                ]),
                (
                    .lines,
                    ["Step 4 of 6 [b]", "Your wird, the way you read [h]", "Tap the text once each time you say it."]
                ),
                (.place, ["Step 5 of 6 [b]", "Your wird, each part at its time [h]"]),
            ]
            for (step, expected) in steps {
                try await Screen.show(FirstOpenView(step: .constant(step)), in: app) {
                    try await $0.says(expected)
                }
            }
        }

        @Test func theScrubGoesBackOneStep() async throws {
            var went: FirstOpenStep?
            let view = FirstOpenView(step: Binding { .choose } set: { went = $0 })
            try await Screen.show(view, in: .bundledPreview(language: .english)) { screen in
                let isAnswered = try await comes { screen.scrub() }
                let isBack = try await comes { went == .wird }
                #expect(isAnswered && isBack)
            }
        }
    }
}
