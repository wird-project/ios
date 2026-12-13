import Foundation

/// One hadith as its collection has it.
public struct HadithText: Identifiable, Sendable, Equatable {
    public let id: Int
    /// The words of the hadith, without its chain.
    public let matn: String
    /// Where it stands: a line for each collection.
    public let reference: String

    public init(id: Int, matn: String, reference: String) {
        self.id = id
        self.matn = matn
        self.reference = reference
    }
}

public extension HadithText {
    /// The work and the number in it, apart from how the Collection refers to it:
    /// «Sahih Muslim 2691» and «Muslim 4/2071».
    var work: (title: String, number: String) {
        let head = reference.components(separatedBy: " (").first ?? reference
        guard let digit = head.firstIndex(where: \.isNumber) else { return (head, "") }
        return (head[..<digit].trimmingCharacters(in: .whitespaces), String(head[digit...]))
    }

    var collectionReference: String? {
        guard let open = reference.range(of: " ("), reference.hasSuffix(")") else { return nil }
        return String(reference[open.upperBound...].dropLast())
    }

    /// Where the words stand in the hadith, letter for letter but for vowels, joining strokes and punctuation. Nothing
    /// where the hadith words them otherwise.
    func places(of words: String) -> [Range<String.Index>] {
        let sought = Self.words(in: words).map(\.letters)
        let held = Self.words(in: matn)
        guard !sought.isEmpty, held.count >= sought.count else { return [] }
        return (0 ... held.count - sought.count).compactMap { start in
            let stretch = held[start ..< start + sought.count]
            guard let first = stretch.first, let last = stretch.last,
                  zip(stretch, sought).allSatisfy({ $0.letters == $1 })
            else { return nil }
            return first.range.lowerBound ..< last.range.upperBound
        }
    }

    private static func words(in text: String) -> [(letters: [Unicode.Scalar], range: Range<String.Index>)] {
        text.split { !$0.unicodeScalars.contains(where: \.properties.isAlphabetic) }.compactMap { word in
            var letters: [Unicode.Scalar] = []
            for scalar in word.unicodeScalars {
                switch scalar {
                case "\u{0640}": continue
                case "\u{0622}", "\u{0623}", "\u{0625}", "\u{0671}": letters.append("\u{0627}")
                case "\u{0649}": letters.append("\u{064A}")
                default:
                    if scalar.properties.generalCategory == .otherLetter {
                        letters.append(scalar)
                    }
                }
            }
            return letters.isEmpty ? nil : (letters, word.startIndex ..< word.endIndex)
        }
    }
}
