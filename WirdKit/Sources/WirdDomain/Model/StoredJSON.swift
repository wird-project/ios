import Foundation

public extension Encodable {
    /// This value as text a store can keep.
    var storedJSON: String {
        get throws {
            guard let json = try String(data: JSONEncoder().encode(self), encoding: .utf8) else {
                throw CocoaError(.fileWriteInapplicableStringEncoding)
            }
            return json
        }
    }
}

public extension Decodable {
    /// Reads back what `storedJSON` wrote.
    init(storedJSON json: String) throws {
        self = try JSONDecoder().decode(Self.self, from: Data(json.utf8))
    }
}
