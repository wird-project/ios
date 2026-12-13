import Foundation

/// The id of a Collection, a Program or a Practice: one the corpus ships, or one of the reader's own. One type serves
/// all
/// three, because what is stored points at either kind and in one form of text.
public enum ContentID: Hashable, Sendable, Codable {
    case shipped(Int)
    case own(UUID)

    /// The corpus's id, or `nil` where this is the reader's own.
    public var shippedID: Int? {
        guard case let .shipped(id) = self else { return nil }
        return id
    }

    /// The id of the reader's own, or `nil` where the corpus ships this.
    public var ownID: UUID? {
        guard case let .own(id) = self else { return nil }
        return id
    }

    /// The one text form — `pack.<id>` or `custom.<uuid>` — for identifiers and stored columns, never for a reader.
    public var identifierToken: String {
        switch self {
        case let .shipped(id): Self.shippedPrefix + String(id)
        case let .own(id): Self.ownPrefix + id.uuidString
        }
    }

    /// Reads back what `identifierToken` wrote, or `nil` where the text is not one.
    public init?(identifierToken token: String) {
        let shippedText = token.dropFirst(Self.shippedPrefix.count)
        let ownText = String(token.dropFirst(Self.ownPrefix.count))

        if token.hasPrefix(Self.shippedPrefix), let shipped = Int(shippedText) {
            self = .shipped(shipped)
        } else if token.hasPrefix(Self.ownPrefix), let own = UUID(uuidString: ownText) {
            self = .own(own)
        } else {
            return nil
        }
    }

    // These words are stored on readers' phones, so they stay.
    private static let shippedPrefix = "pack."
    private static let ownPrefix = "custom."

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let shipped = try? container.decode(Int.self) {
            self = .shipped(shipped)
            return
        }
        let raw = try container.decode(String.self)
        guard let own = UUID(uuidString: raw) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "An id is the corpus's number or the reader's own UUID"
            )
        }
        self = .own(own)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case let .shipped(id): try container.encode(id)
        case let .own(id): try container.encode(id.uuidString)
        }
    }
}

/// Written into a string, an id is the text it is stored as.
extension ContentID: CustomStringConvertible {
    public var description: String { identifierToken }
}
