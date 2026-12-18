import Foundation
import Observation
import os
import WirdData
import WirdDomain
import WirdStore
import WirdUI

/// The way into the app: opens what the reader keeps and builds the models over it.
@Observable
final class AppLaunch {
    /// `nil` while the reader's data does not open. Its file stays as it is.
    private(set) var models: AppModels?

    /// The settings the app reads and writes.
    private let settings: UserDefaults

    #if DEBUG
        private var failuresLeft = UITestLaunch.failuresToOpen
    #endif

    init() {
        #if DEBUG
            settings = UITestLaunch.settings() ?? .standard
        #else
            settings = .standard
        #endif
        Self.startNew(settings)
        open()
    }

    /// Opens the data where it is not open yet. It does nothing once it is.
    func open() {
        guard models == nil else { return }
        do {
            let models = try models(over: openDatabase())
            models.stores.library.finishDeleting()
            Self.takeOver(settings, into: models.stores)
            #if DEBUG
                models.fillForUITesting()
            #endif
            self.models = models
        } catch {
            Logger.app.error("The reader's data does not open: \(error.kind, privacy: .public) \(error)")
        }
    }

    private func openDatabase() throws -> UserDatabase {
        #if DEBUG
            if failuresLeft > 0 {
                failuresLeft -= 1
                throw CocoaError(.fileReadCorruptFile)
            }
            let database = try UserDatabase(inMemory: UITestLaunch.isIsolated, logger: StoreLog())
            database.savesNothing = UITestLaunch.savesNothing
            return database
        #else
            return try UserDatabase(inMemory: false, logger: StoreLog())
        #endif
    }

    private func models(over database: UserDatabase) -> AppModels {
        AppModels(
            database: database, settings: settings, corpus: corpus(),
            searchFolder: .cachesDirectory.appending(path: "Search", directoryHint: .isDirectory),
            location: LocationProvider(settings: settings), notificationCenter: LiveNotificationCenter()
        )
    }

    private func corpus() -> Corpus {
        let download = QuranDownload()
        let makeReader = { (language: WirdLanguage) in
            try CorpusReader(language: language, translation: language, quranFiles: download.files(language))
        }
        #if DEBUG
            if let wait = UITestLaunch.quranWait {
                return Corpus(language: .app, standingAt: wait, makeReader: makeReader)
            }
        #endif
        return Corpus(language: .app, download: download, makeReader: makeReader)
    }

    /// A new install reads the Qurʾān freely on Linen. One that is past the welcome stays on the plain page.
    static func startNew(_ settings: UserDefaults) {
        guard settings.object(forKey: SettingKey.firstOpen) == nil else { return }
        settings.set(ReadingGround.colour(.linen).rawValue, forKey: SettingKey.freeGround)
    }

    /// Builds up to 8 kept two things of the reader's in the settings. A new Program not saved yet goes, and the shares
    /// opened are kept with My Wird.
    static func takeOver(_ settings: UserDefaults, into stores: UserStores) {
        if let token = settings.string(forKey: SettingKey.unsavedProgram) {
            ContentID(identifierToken: token).map(stores.library.deleteProgram)
        }
        for token in settings.stringArray(forKey: SettingKey.openedShares) ?? [] {
            ContentID(identifierToken: token).map { stores.myWird.keepShareOpened(true, of: $0) }
        }
        settings.removeObject(forKey: SettingKey.unsavedProgram)
        settings.removeObject(forKey: SettingKey.openedShares)
    }
}
