import Foundation
import GRDB
import WirdDomain

/// The corpus in the bundle and the Qurʾān's file, read as one database that is never written.
public final class CorpusReader: CorpusReading {
    /// Why the reader could not be made, or was asked for what it does not hold.
    public enum ReaderError: Error, CustomStringConvertible {
        case missingResource(String)
        case notAQuranSelection
        case unknownLine(String, page: Int)

        public var description: String {
            switch self {
            case let .missingResource(name): "Bundled database \(name) is missing from the app bundle."
            case .notAQuranSelection: "A Selection that is not of the Qurʾān was asked of the Qurʾān."
            case let .unknownLine(kind, page): "Page \(page) has a line of a kind this build does not know: \(kind)."
            }
        }
    }

    /// The language the corpus's own words are read in.
    public let language: WirdLanguage

    /// The language the Qurʾān is translated into, or `nil` for a reader who wants none.
    let translation: WirdLanguage?

    private let dbQueue: DatabaseQueue

    /// Whether the corpus's words are read from its English tables.
    var english: Bool { language == .english }

    /// Until there is a Qurʾān file that opens, the Qurʾān's queries throw.
    public let hasQuran: Bool

    /// Whether the Qurʾān's file holds a translation and the sūrahs' Latin names, for a reader who wants them. The
    /// Arabic file, which is read in English until the English one is there, has neither.
    let isTranslated: Bool

    /// The format of the Qurʾān's file that these queries read.
    public static let quranFormat = 1

    /// The adhkār, hadith and Programs come from the corpus in the bundle, the Qurʾān from the first of `quranFiles`
    /// that opens, or else from one a build from Xcode bundled.
    public convenience init(
        language: WirdLanguage, translation: WirdLanguage?, bundle: Bundle = .main, quranFiles: [URL] = []
    ) throws {
        guard let adhkarPath = bundle.path(forResource: "corpus-en", ofType: "sqlite") else {
            throw ReaderError.missingResource("corpus-en.sqlite")
        }
        let bundled = bundle.path(forResource: Self.quranFileName(translation ?? language), ofType: "sqlite")
        try self.init(
            language: language, translation: translation, adhkarPath: adhkarPath,
            quranPaths: quranFiles.map(\.path) + [bundled].compactMap(\.self)
        )
    }

    /// The Qurʾān file for a language, without its extension: the English one also holds the Arabic.
    public static func quranFileName(_ language: WirdLanguage) -> String {
        "quran-\(language.rawValue)"
    }

    /// The first of the Qurʾān's files that opens is read; a damaged one, or one of another format, counts as none.
    init(language: WirdLanguage, translation: WirdLanguage?, adhkarPath: String, quranPaths: [String]) throws {
        self.language = language
        self.translation = translation
        var config = Configuration()
        config.readonly = true
        let queue = try DatabaseQueue(path: adhkarPath, configuration: config)
        dbQueue = queue
        hasQuran = quranPaths.contains { Self.attach($0, to: queue) }
        let isOfATranslation = try? queue.read { try $0.tableExists("quran_surah_translation", in: "quran") }
        isTranslated = hasQuran && (translation ?? language) != .arabic && isOfATranslation == true
    }

    private static func attach(_ path: String, to queue: DatabaseQueue) -> Bool {
        queue.inDatabase { database in
            do {
                try database.execute(sql: "ATTACH DATABASE ? AS quran", arguments: [path])
            } catch {
                return false
            }
            if (try? Int.fetchOne(database, sql: "PRAGMA quran.user_version")) == quranFormat {
                return true
            }
            try? database.execute(sql: "DETACH DATABASE quran")
            return false
        }
    }

    /// The format a downloaded Qurʾān file says it is in.
    public static func quranFormat(at path: String) throws -> Int {
        var config = Configuration()
        config.readonly = true
        return try DatabaseQueue(path: path, configuration: config).read {
            try Int.fetchOne($0, sql: "PRAGMA user_version") ?? 0
        }
    }

    /// Reads the corpus and the Qurʾān's file in one go.
    func read<Value>(_ value: (Database) throws -> Value) throws -> Value {
        try dbQueue.read(value)
    }

    /// Every row of one query, each made into a value.
    func rows<Value>(
        _ sql: String, _ arguments: StatementArguments = [], _ value: (Row) throws -> Value
    ) throws -> [Value] {
        try read { try Row.fetchAll($0, sql: sql, arguments: arguments).map(value) }
    }
}
