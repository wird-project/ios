import WirdDomain

/// The log, as the stores write to it. The app gives them its own, a test one that it can read.
public nonisolated protocol StoreLogging: Sendable {
    /// What helps to follow the code.
    func debug(_ message: String)
    /// What went wrong. The message holds nothing of the reader's: the cause can, so the log keeps it private.
    func error(_ message: String, _ cause: (any Error)?)
}

/// Reads what a row keeps as text. Text this build cannot read stays in its row, for a build that can, and the log says
/// so without the text: it can hold the reader's own words.
nonisolated extension StoreLogging {
    func read<Value: Decodable>(_ json: String?, as _: Value.Type = Value.self) -> Value? {
        guard let json else { return nil }
        do {
            return try Value(storedJSON: json)
        } catch {
            self.error("A stored \(Value.self) cannot be read", error)
            return nil
        }
    }

    func readID(_ token: String) -> ContentID? {
        let id = ContentID(identifierToken: token)
        if id == nil {
            error("A stored identity cannot be read: \(token)", nil)
        }
        return id
    }
}
