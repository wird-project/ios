import Foundation

/// An āyah as Search reads it: where it stands, its print's words, and its translation.
public struct SearchedAyah: Sendable, Equatable {
    /// Where it stands.
    public let place: MushafPlace
    /// `text_qpc_hafs`, byte-for-byte.
    public let arabic: String
    /// Its translation, where the reader has one.
    public let translation: String?

    public init(place: MushafPlace, arabic: String, translation: String?) {
        self.place = place
        self.arabic = arabic
        self.translation = translation
    }
}
