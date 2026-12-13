/// How the printed muṣḥaf is numbered.
public enum Mushaf {
    /// Its printed pages.
    public static let pages = 1 ... 604
    /// Its sūrahs.
    public static let surahs = 1 ... 114
    /// Its thirty parts.
    public static let juz = 1 ... 30
    /// The halves of its juzʾ.
    public static let hizb = 1 ... 60

    /// The id of an āyah: its sūrah's number times a thousand, and its own number in it.
    public static func ayah(_ number: Int, ofSurah surah: Int) -> Int {
        surah * 1000 + number
    }

    /// The sūrah an āyah's id names.
    public static func surah(ofAyah id: Int) -> Int {
        id / 1000
    }

    /// An āyah's number in its sūrah.
    public static func numberInSurah(ofAyah id: Int) -> Int {
        id % 1000
    }

    /// Whether a sūrah begins with this āyah.
    public static func beginsSurah(_ id: Int) -> Bool {
        numberInSurah(ofAyah: id) == 1
    }
}
