import SwiftUI
import WirdDomain
import WirdStore

#if DEBUG
    /// Puts a part of a screen in an app of its own: `#Preview(traits: .english)`.
    struct SampleApp: PreviewModifier {
        static let english = AppModels.withNotes()
        static let arabic = AppModels.withNotes(language: .arabic)

        var isArabic = false
        var textSize = DynamicTypeSize.large

        func body(content: Content, context _: Void) -> some View {
            content
                .dynamicTypeSize(textSize)
                .environment(\.locale, Locale(identifier: isArabic ? "ar" : "en"))
                .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
                .models(isArabic ? Self.arabic : Self.english)
        }
    }

    extension PreviewTrait where T == Preview.ViewTraits {
        static var english: PreviewTrait { .modifier(SampleApp()) }
        static var arabic: PreviewTrait { .modifier(SampleApp(isArabic: true)) }
        static var largest: PreviewTrait { .modifier(SampleApp(textSize: .accessibility5)) }
    }

    extension Program {
        /// When mounting an animal: two Practices, and no time.
        static var sample: Program { shipped(9501) }
        /// Morning.
        static var timedSample: Program { shipped(2701) }

        private static func shipped(_ id: Int) -> Program {
            SampleApp.english.stores.library.programs.first { $0.id == .shipped(id) }
                ?? Program(id: .shipped(id), position: 1, name: "Sample", arabicName: nil, schedule: nil, practices: [])
        }

        /// The words of its first Practice.
        var sampleWords: PracticeWords {
            practices.first.map(SampleApp.english.words(of:)) ?? .empty
        }
    }
#endif
