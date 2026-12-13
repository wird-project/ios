import Foundation

/// One Selection inside a Program, with its count or its share, and its proof.
public struct Practice: Identifiable, Sendable, Hashable, Codable {
    public let id: ContentID
    /// What is said.
    public var selection: Selection
    /// How many times, or `nil` where it is said once.
    public var goal: Goal?
    /// How much is read each time — `nil` where the Practice is said whole, outside a Qurʾān Reading.
    public var share: Share?
    /// The ids of the hadith the corpus gives as its proof. Empty on the reader's own.
    public let proof: [Int]

    enum CodingKeys: String, CodingKey {
        case id, selection, goal, share, proof
    }

    public init(
        id: ContentID,
        selection: Selection,
        goal: Goal?,
        share: Share? = nil,
        proof: [Int]
    ) {
        self.id = id
        self.selection = selection
        self.goal = goal
        self.share = share
        self.proof = proof
    }

    /// The same text with its count or share, for another Program. Its proof stays where it was: the copy is the
    /// reader's own.
    public var copied: Practice {
        Practice(id: .own(UUID()), selection: selection, goal: goal, share: share, proof: [])
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(ContentID.self, forKey: .id)
        selection = try container.decode(Selection.self, forKey: .selection)
        goal = try container.decodeIfPresent(Goal.self, forKey: .goal)
        share = try container.decodeIfPresent(Share.self, forKey: .share)
        proof = try container.decodeIfPresent([Int].self, forKey: .proof) ?? []
    }
}
