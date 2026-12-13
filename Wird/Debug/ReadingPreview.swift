import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

#if DEBUG
    /// A shipped Program's sitting, for the previews of the reading screen and its parts.
    struct ReadingPreview<Content: View>: View {
        private let models: AppModels
        private let opening: ReadingOpening?
        private let content: (ReadingOpening, AppModels) -> Content

        /// `said` is how many of its Practices are said, from the first.
        init(
            _ programID: Int = 9501, said: Int = 0, mode: ReadingMode = .lines, language: WirdLanguage = .english,
            @ViewBuilder content: @escaping (ReadingOpening, AppModels) -> Content
        ) {
            let models = AppModels.bundledPreview(language: language)
            models.settings.set(mode.rawValue, forKey: SettingKey.programView)
            let program = models.stores.library.programs.first { $0.id == .shipped(programID) }
            var opening = program.flatMap { models.openings.reading($0, as: nil) }
            for practice in program?.practices.prefix(said) ?? [] {
                opening = opening.map { models.openings.record(.setCompleted(true), on: practice.id, in: $0) }
            }
            self.models = models
            self.opening = opening
            self.content = content
        }

        var body: some View {
            if let opening {
                content(opening, models)
                    .environment(\.locale, Locale(identifier: isArabic ? "ar" : "en"))
                    .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
                    .models(models)
            }
        }

        private var isArabic: Bool { models.corpus.language == .arabic }
    }

    extension AppModels {
        func words(of practice: Practice) -> PracticeWords {
            corpus.words(of: practice, notes: stores.notes)
        }
    }
#endif
