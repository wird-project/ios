import CryptoKit
import Foundation
import WirdDomain

nonisolated struct ReminderKey: Equatable {
    enum Edge: String {
        case start, end
    }

    static let prefix = "reminder"

    let entryID: UUID
    let edge: Edge
    let windowStart: Date
    let signature: String

    var identifier: String {
        [Self.prefix, entryID.uuidString, edge.rawValue, Self.stamp(windowStart), signature].joined(separator: ".")
    }

    init(entryID: UUID, edge: Edge, windowStart: Date, shapedBy inputs: [String]) {
        self.entryID = entryID
        self.edge = edge
        self.windowStart = windowStart
        signature = Self.digest(of: inputs)
    }

    init?(identifier: String) {
        let parts = identifier.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 5, parts[0] == Self.prefix,
              let entryID = UUID(uuidString: parts[1]),
              let edge = Edge(rawValue: parts[2]),
              let stamp = Int(parts[3])
        else { return nil }

        self.entryID = entryID
        self.edge = edge
        windowStart = Date(timeIntervalSince1970: TimeInterval(stamp))
        signature = parts[4]
    }

    /// Whether this is the same reminder of the same opening, though its prayer times moved by some minutes.
    func reminds(of fire: ReminderFire) -> Bool {
        entryID == fire.entryID && edge == fire.edge && windowStart.isSameOpening(as: fire.window.startAt)
    }

    private static func stamp(_ instant: Date) -> String {
        String(Int(instant.timeIntervalSince1970.rounded()))
    }

    private static func digest(of inputs: [String]) -> String {
        SHA256.hash(data: Data(inputs.joined(separator: "\u{1F}").utf8))
            .prefix(8)
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
