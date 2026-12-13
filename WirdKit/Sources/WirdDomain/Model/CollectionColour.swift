/// A Collection's cover, in the order the reader is offered them.
public enum CollectionColour: String, CaseIterable, Sendable {
    case rosewood, henna, saffron, leather, olive, emerald, ink, indigo, violet, pomegranate, parchment

    /// The first the other Collections do not wear, or the first when every one is worn.
    public static func unused(besides worn: some Sequence<CollectionColour>) -> CollectionColour {
        let worn = Set(worn)
        return allCases.first { !worn.contains($0) } ?? .rosewood
    }
}
