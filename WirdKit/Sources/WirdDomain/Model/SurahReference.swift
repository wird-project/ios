import Foundation

/// A sūrah's name and length, without its text.
public struct SurahReference: Identifiable, Sendable, Equatable {
    public let id: Int
    /// Its name as the muṣḥaf has it.
    public let arabicName: String
    /// Its name in Latin letters, empty where the file has none.
    public let nameSimple: String
    /// How many āyāt it has.
    public let ayahCount: Int

    public init(id: Int, arabicName: String, nameSimple: String, ayahCount: Int) {
        self.id = id
        self.arabicName = arabicName
        self.nameSimple = nameSimple
        self.ayahCount = ayahCount
    }
}
