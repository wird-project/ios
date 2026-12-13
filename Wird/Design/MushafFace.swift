import CoreText
import Foundation
import Observation
import os
import WirdDomain
import WirdUI

/// The fonts the muṣḥaf is drawn in: one a page, one for the sūrahs' names in their frames, one for the basmala.
@Observable
final class MushafFace {
    static let cachedPages = 5

    /// How wide a line of the print is, in ems: its widest line, of the 8,790 that are set to both margins. The print
    /// fills every such line to the same width, so at this one the gaps between words are its own. It is kept as a
    /// number because finding it opens all 604 fonts; a test finds it again.
    static let printMeasureEm: CGFloat = 16.1476

    /// The gap between two words, in ems, in the middle line of the whole print. It is for pages 1 and 2, whose short
    /// lines say nothing of it. A test finds it again.
    static let printGapEm: CGFloat = 0.0684

    /// The one sign the fonts draw the basmala from. For drawing only (docs/rules.md, Rule 3).
    static let basmala = "\u{FDFD}"

    private static let bannerNamesResource = "header-surah-name"
    private static let commonResource = "quran-common"

    private static let packFormat = "woff2"

    private let bundle: Bundle
    @ObservationIgnored private var pages: [Int: CGFont] = [:]
    @ObservationIgnored private var recency: [Int] = []
    @ObservationIgnored private var ancillary: [String: CGFont] = [:]
    @ObservationIgnored private var gaps: [Int: CGFloat] = [:]

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    /// The font of one page, or `nil` where its file is not there.
    func page(_ page: Int, size: CGFloat) -> CTFont? {
        guard let graphics = pageFont(page) else { return nil }
        return CTFontCreateWithGraphicsFont(graphics, size, nil, nil)
    }

    /// The gap between two words of this page, in ems, for its centred lines: the middle one of its full lines.
    func gapEm(for page: MushafPage) -> CGFloat {
        if let cached = gaps[page.number] {
            return cached
        }
        let gap = measuredGap(for: page) ?? Self.printGapEm
        gaps[page.number] = gap
        return gap
    }

    private func measuredGap(for page: MushafPage) -> CGFloat? {
        // Pages 1 and 2 print only short lines, so they have no gap of their own.
        guard page.number > 2, let face = self.page(page.number, size: GlyphMeasure.size) else { return nil }
        let resolved = page.lines
            .map { $0.kind == .ayah ? $0.words.flatMap(\.pieces) : [] }
            .filter { $0.count > 1 }
            .map { pieces in
                let ink = pieces.reduce(0.0) { $0 + GlyphMeasure.drawnWidth(of: $1, in: face) }
                return (Double(Self.printMeasureEm) - ink) / Double(pieces.count - 1)
            }
            .sorted()
        guard !resolved.isEmpty else { return nil }
        return CGFloat(resolved[resolved.count / 2])
    }

    /// The font of the sūrahs' names, outside the page.
    func surahNames(size: CGFloat) -> CTFont? {
        ancillaryFont(SurahGlyph.resourceName).map { CTFontCreateWithGraphicsFont($0, size, nil, nil) }
    }

    /// The face that sets `code`, from `header(surah:)`, in a banner: QUL's banner names have no al-Fātiḥah.
    func bannerName(_ code: String, size: CGFloat) -> CTFont? {
        [ancillaryFont(Self.bannerNamesResource), ancillaryFont(SurahGlyph.resourceName)]
            .compactMap { $0.map { CTFontCreateWithGraphicsFont($0, size, nil, nil) } }
            .first { (CTFontCopyCharacterSet($0) as CharacterSet).isSuperset(of: CharacterSet(charactersIn: code)) }
    }

    /// The font the basmala above a sūrah is drawn in.
    func common(size: CGFloat) -> CTFont? {
        ancillaryFont(Self.commonResource).map { CTFontCreateWithGraphicsFont($0, size, nil, nil) }
    }

    /// The code a sūrah's name is drawn from, in either font of names.
    static func header(surah: Int) -> String {
        SurahGlyph.text(surah: surah) ?? ""
    }

    static func resourceName(page: Int) -> String {
        "QCF2" + String(format: "%03d", page)
    }

    private func pageFont(_ page: Int) -> CGFont? {
        guard Mushaf.pages.contains(page) else { return nil }
        if let cached = pages[page] {
            touch(page)
            return cached
        }
        guard let font = load(Self.resourceName(page: page)) else { return nil }
        pages[page] = font
        touch(page)
        evictBeyondLimit()
        return font
    }

    private func ancillaryFont(_ name: String) -> CGFont? {
        if let cached = ancillary[name] {
            return cached
        }
        guard let font = load(name) else { return nil }
        ancillary[name] = font
        return font
    }

    private func load(_ name: String) -> CGFont? {
        guard let url = bundle.url(forResource: name, withExtension: Self.packFormat),
              let provider = CGDataProvider(url: url as CFURL), let font = CGFont(provider)
        else {
            Logger.app.error("The font \(name, privacy: .public) could not be read")
            return nil
        }
        return font
    }

    private func touch(_ page: Int) {
        recency.removeAll { $0 == page }
        recency.append(page)
    }

    private func evictBeyondLimit() {
        while recency.count > Self.cachedPages {
            pages.removeValue(forKey: recency.removeFirst())
        }
    }
}
