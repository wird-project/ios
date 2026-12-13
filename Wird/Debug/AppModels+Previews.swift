import Foundation
import WirdData
import WirdDomain
import WirdStore

#if DEBUG
    extension AppModels {
        static let previewCoordinate = Coordinate(latitude: 21.4225, longitude: 39.8262)

        /// The app over a corpus with no sacred text.
        static func preview(language: WirdLanguage = .arabic, now: @escaping () -> Date = { .now }) -> AppModels {
            inMemory(
                Corpus(language: language) { PreviewCorpusReader(language: $0, translation: $0) }, now: now
            )
        }

        /// The app over the shipped corpus, with nothing kept, at a place or at none.
        static func bundledPreview(
            language: WirdLanguage = .arabic, waiting: QuranWait? = nil, searchFolder: URL? = nil,
            at place: Coordinate? = previewCoordinate, now: @escaping () -> Date = { .now }
        ) -> AppModels {
            let corpus = Corpus(language: language, standingAt: waiting) {
                try CorpusReader(language: $0, translation: $0, bundle: .main)
            }
            return inMemory(corpus, searchFolder: searchFolder, location: .pinned(place), now: now)
        }

        /// Keeps nothing after it: its data in memory, its settings its own, its reminders recorded.
        static func inMemory(
            _ corpus: Corpus, database: UserDatabase? = nil, searchFolder: URL? = nil,
            location: LocationProvider = .pinned(previewCoordinate),
            notificationCenter: any NotificationCentering = RecordingNotificationCenter(),
            now: @escaping () -> Date = { .now }
        ) -> AppModels {
            guard let database = database ?? (try? UserDatabase(inMemory: true, logger: StoreLog())) else {
                fatalError("Could not open the preview's data")
            }
            return AppModels(
                database: database, settings: .ownForPreview(), corpus: corpus, searchFolder: searchFolder,
                location: location, notificationCenter: notificationCenter, now: now
            )
        }

        /// The shipped corpus, with a few Notes of the reader's.
        static func withNotes(language: WirdLanguage = .english) -> AppModels {
            let models = bundledPreview(language: language)
            models.writeNotesForUITesting()
            return models
        }

        /// The shipped corpus with these Programs in My Wird, at a place or at none.
        static func withMyWird(
            _ programs: [Int] = [2701, 2702, 1001, 6801, 11901], language: WirdLanguage = .english,
            at place: Coordinate? = previewCoordinate, then fill: (AppModels) -> Void = { _ in }
        ) -> AppModels {
            let models = bundledPreview(language: language, at: place)
            models.selectForUITesting(programIDs: programs)
            fill(models)
            return models
        }

        /// The shipped corpus, with three āyāt bookmarked.
        static func withBookmarks() -> AppModels {
            let models = bundledPreview(language: .english)
            for ayahID in [2255, 18010, 36001] {
                models.stores.places.addBookmark(at: ayahID)
            }
            return models
        }
    }

    extension UserDefaults {
        private static var made = 0

        /// Empty settings of their own. Their names begin again at each launch, so that few files are left behind.
        static func ownForPreview() -> UserDefaults {
            made += 1
            let name = "preview-\(made)"
            guard let settings = UserDefaults(suiteName: name) else {
                fatalError("Could not create the preview's settings")
            }
            settings.removePersistentDomain(forName: name)
            return settings
        }
    }
#endif
