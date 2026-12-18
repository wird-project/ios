import WirdDomain

/// Every key the app keeps in its settings. The keys of the reading are also those the notification reads.
public enum SettingKey {

    // MARK: - The reading

    /// Whether a Program's Arabic is shown.
    public static let arabic = "reading.arabic"
    /// Whether a Program's translation is shown.
    public static let translation = "reading.translation"
    /// Whether a Program's transliteration is shown.
    public static let transliteration = "reading.transliteration"
    /// The steps from the phone's text size.
    public static let textSize = "appearance.textSize.reading"
    /// How strongly the reading vibrates.
    public static let vibration = "reading.vibration"
    /// What a reading stands on.
    public static let ground = "reading.ground"
    /// What the Qurʾān read freely stands on while the ground chosen is none of its own. Only a new install keeps one.
    public static let freeGround = "reading.ground.free"
    /// How a Program is read, Lines, Scroll or Page.
    public static let programView = "reading.view.program"
    /// How a Program of the Qurʾān is read. The Qurʾān read freely always opens in Page.
    public static let quranProgramView = "reading.view.quranProgram"
    /// Whether a count reached brings the next Practice up in Scroll.
    public static let moveToNext = "reading.moveToNext"

    // MARK: - The muṣḥaf

    /// Whether the muṣḥaf's scroll shows the Arabic.
    public static let mushafArabic = "mushaf.arabic"
    /// Whether the muṣḥaf's scroll shows the translation.
    public static let mushafTranslation = "mushaf.translation"
    /// The juzʾ folded in the list of sūrahs, a bit for each.
    public static let foldedSurahs = "quran.surahs.folded"
    /// The juzʾ folded in the list of quarters, a bit for each.
    public static let foldedJuz = "quran.juz.folded"

    // MARK: - The first open

    /// The step the reader is at, or that they are done.
    public static let firstOpen = "firstOpen.step"
    /// What was chosen so far, until it is kept.
    public static let firstOpenChoices = "firstOpen.choices"

    // MARK: - The rest

    /// What builds up to 8 left here: the Program a new one was being made in.
    public static let unsavedProgram = "unsavedProgram"
    /// What builds up to 8 left here: the Programs whose share was opened and not begun.
    public static let openedShares = "openedShares"
    /// The last known place's latitude.
    public static let latitude = "location.latitude"
    /// The last known place's longitude.
    public static let longitude = "location.longitude"

    // MARK: - The Qurʾān's download

    /// When the server was last asked for a newer file in this language.
    public static func quranCheckedAt(_ language: WirdLanguage) -> String {
        "quran.checkedAt.\(language.rawValue)"
    }

    /// The checksum of the file kept in this language.
    public static func quranChecksum(_ language: WirdLanguage) -> String {
        "quran.sha256.\(language.rawValue)"
    }

    /// The name of this phone's App Attest key.
    public static let quranAttestKey = "quranAttestKeyID"
    /// The name of a key made while Apple's server was out of reach, which waits to be attested.
    public static let quranWaitingKey = "quranWaitingKeyID"
    /// What the last download did, for the debug sheet.
    public static let quranDownloadSteps = "quranDownloadSteps"
}
