import WirdDomain

/// A sūrah's name as the print writes it: one letter of the muṣḥaf's face of sūrah names.
public enum SurahGlyph {
    /// The face's file.
    public static let resourceName = "surah-name-v4"

    private static let base: UInt32 = 0xE000

    /// The letter that draws the name of this sūrah; none for a number the muṣḥaf does not have.
    public static func text(surah: Int) -> String? {
        guard Mushaf.surahs.contains(surah) else { return nil }
        return UnicodeScalar(base + UInt32(surah)).map { String($0) }
    }
}
