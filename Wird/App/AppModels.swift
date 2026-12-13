import Foundation
import SwiftUI
import WirdData
import WirdDomain
import WirdStore
import WirdUI

/// Builds the app's models, and nothing else. Each is in the environment by itself, and a view asks for those it needs.
struct AppModels {
    /// The time that sittings and reminders go by.
    let now: () -> Date
    let settings: UserDefaults
    let corpus: Corpus
    let search: SearchIndex
    let stores: UserStores
    let times: PlaceAndTimes
    let openings: Openings
    let reminders: Reminders
    let pictures: ProgramPictures
    let foldedJuz: FoldedJuz
    let mushafFaces = MushafFace()

    init(
        database: UserDatabase,
        settings: UserDefaults,
        corpus: Corpus,
        searchFolder: URL?,
        location: LocationProvider,
        notificationCenter: any NotificationCentering,
        now: @escaping () -> Date = { .now }
    ) {
        self.now = now
        self.settings = settings
        self.corpus = corpus
        search = SearchIndex(corpus: corpus, folder: searchFolder)
        stores = UserStores(database: database) {
            let reader = try corpus.reader()
            return try ShippedLibrary(collections: reader.collections(), programs: reader.programs())
        }
        stores.library.nameUnnamed { [corpus, weak notes = stores.notes] first in
            let words = first.flatMap { first in notes.map { corpus.words(of: first, notes: $0) } }
            return Program.nameTaken(from: first, saying: words, in: corpus.language.locale)
        }
        times = PlaceAndTimes(location: location, prayer: stores.prayer)
        openings = Openings(stores: stores, times: times, corpus: corpus, now: now)
        reminders = Reminders(
            stores: stores, times: times, openings: openings, corpus: corpus,
            center: notificationCenter, now: now
        )
        pictures = ProgramPictures(library: stores.library)
        foldedJuz = FoldedJuz(settings: settings)
    }
}

extension View {
    /// Puts the app's models in the environment, for the app, a preview and a test alike.
    func models(_ models: AppModels) -> some View {
        environment(models.corpus)
            .environment(models.search)
            .environment(models.reminders)
            .environment(models.openings)
            .environment(models.times)
            .environment(models.stores.database)
            .environment(models.stores.library)
            .environment(models.stores.myWird)
            .environment(models.stores.sittings)
            .environment(models.stores.notes)
            .environment(models.stores.places)
            .environment(models.stores.prayer)
            .environment(models.foldedJuz)
            .environment(models.pictures)
            .environment(models.mushafFaces)
            .defaultAppStorage(models.settings)
    }
}
