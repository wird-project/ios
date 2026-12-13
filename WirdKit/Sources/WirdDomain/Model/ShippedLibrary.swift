/// The Collections and Programs of the corpus, read together.
public struct ShippedLibrary: Sendable {
    /// In the corpus's order.
    public let collections: [ShippedCollection]
    /// Collection by Collection, in the corpus's order.
    public let programs: [Program]

    public init(collections: [ShippedCollection], programs: [Program]) {
        self.collections = collections
        self.programs = programs
    }
}
