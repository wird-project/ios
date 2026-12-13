import WirdDomain

/// The six stores of what the reader keeps, over one database.
public struct UserStores {
    /// What they all read and write.
    public let database: UserDatabase
    /// The Collections and Programs.
    public let library: LibraryStore
    /// My Wird.
    public let myWird: MyWirdStore
    /// What was said and read.
    public let sittings: SittingStore
    /// The Sets and their Notes.
    public let notes: NoteStore
    /// The bookmarks and recent places of the muṣḥaf.
    public let places: QuranPlaceStore
    /// The choices for the prayer times.
    public let prayer: PrayerSettingsStore

    /// `shipped` reads the Collections and Programs of the corpus.
    public init(database: UserDatabase, shipped: @escaping () throws -> ShippedLibrary) {
        self.database = database
        library = LibraryStore(database, shipped: shipped)
        myWird = MyWirdStore(database, library: library)
        sittings = SittingStore(database, library: library)
        notes = NoteStore(database)
        places = QuranPlaceStore(database)
        prayer = PrayerSettingsStore(database)
    }
}
