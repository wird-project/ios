import Foundation

/// One body of text as the corpus names it.
public struct CorpusIdentity: Sendable, Equatable {
    /// Which one it is.
    public let source: CorpusSource
    /// Its name in the corpus's language.
    public let name: String
    /// Its Arabic name, or `nil` where the corpus has none.
    public let arabicName: String?

    public init(source: CorpusSource, name: String, arabicName: String?) {
        self.source = source
        self.name = name
        self.arabicName = arabicName?.isEmpty == false ? arabicName : nil
    }

    /// Falls back to the base-language name rather than to empty; never returns "".
    public func display(arabicUI: Bool) -> String {
        arabicUI ? (arabicName ?? name) : name
    }
}
