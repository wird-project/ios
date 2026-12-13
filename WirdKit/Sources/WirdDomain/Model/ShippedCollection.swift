import Foundation

/// A Collection of the corpus: one compilation, whole.
public struct ShippedCollection: Identifiable, Sendable, Equatable, BilinguallyNamed {
    /// The corpus's id.
    public let id: Int
    /// Its name in the corpus's language.
    public let name: String?
    /// Its Arabic name.
    public let arabicName: String?
    /// What the name means, in the corpus's language when it is not Arabic.
    public var nameMeaning: String?
    /// Who compiled it.
    public var author: String?
    /// What the corpus says about it.
    public var summary: String?
    /// The cover's colour, one of the Collections' names for it.
    public var colour: String?

    public init(
        id: Int, name: String?, arabicName: String?,
        nameMeaning: String? = nil, author: String? = nil, summary: String? = nil, colour: String? = nil
    ) {
        self.id = id
        self.name = name?.isEmpty == false ? name : nil
        self.arabicName = arabicName?.isEmpty == false ? arabicName : nil
        self.nameMeaning = nameMeaning
        self.author = author
        self.summary = summary
        self.colour = colour
    }
}
