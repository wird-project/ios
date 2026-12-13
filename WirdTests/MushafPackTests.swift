import CoreText
import Foundation
import Testing
@testable import Wird
import WirdData
import WirdDomain

/// The pack's own faces, measured against the layout the corpus carries.
/// Every page-by-page measure comes from one shared pass — see `MushafSweep`.
struct MushafPackTests {
    @Test(.needsQuran) func everyPageFontCarriesItsOwnPostScriptName() throws {
        let sweep = try MushafSweep.measured()
        #expect(
            sweep.missingOrMisnamedFaces.isEmpty,
            "page fonts whose file and name table disagree: \(sweep.missingOrMisnamedFaces)"
        )
    }

    @Test(.needsQuran) func everyGlyphCodeTheCorpusCarriesIsInThatPagesFace() throws {
        let sweep = try MushafSweep.measured()
        #expect(
            sweep.pagesWithUncoveredGlyphs.isEmpty,
            "glyph codes with no glyph in their own page's face: \(sweep.pagesWithUncoveredGlyphs)"
        )
    }

    @Test(.needsQuran) func noLineComposesWiderThanThePrintsBand() throws {
        let sweep = try MushafSweep.measured()
        #expect(sweep.advanceInk.count > 8000, "the layout's lines")
        #expect(
            sweep.advanceInkOutOfBand.isEmpty,
            "lines whose ink leaves the print's band: \(sweep.advanceInkOutOfBand.prefix(10))"
        )
    }

    @Test func theHeaderAndBasmalaGlyphsResolveInTheirOwnFaces() throws {
        let faces = MushafFace()

        let headers = try #require(faces.surahNames(size: 12))
        let headerSet = CTFontCopyCharacterSet(headers) as CharacterSet
        let unresolved = (1 ... 114).filter { surah in
            let glyph = MushafFace.header(surah: surah)
            return glyph.isEmpty || !headerSet.isSuperset(of: CharacterSet(charactersIn: glyph))
        }
        #expect(unresolved.isEmpty, "surahs with no header glyph: \(unresolved)")
        #expect(MushafFace.header(surah: 0).isEmpty)
        #expect(MushafFace.header(surah: 115).isEmpty)

        let common = try #require(faces.common(size: 12))
        let commonSet = CTFontCopyCharacterSet(common) as CharacterSet
        #expect(commonSet.isSuperset(of: CharacterSet(charactersIn: MushafFace.basmala)))

        #expect(MushafFace.header(surah: 101).unicodeScalars.map(\.value) == [0xE065])
        #expect(MushafFace.header(surah: 102).unicodeScalars.map(\.value) == [0xE066])
        #expect(MushafFace.header(surah: 103).unicodeScalars.map(\.value) == [0xE067])
        #expect(Array(MushafFace.basmala.unicodeScalars.map(\.value)) == [0xFDFD])
    }

    @Test func everySurahHasANameForItsBanner() {
        let faces = MushafFace()
        let missing = (1 ... 114).filter { faces.bannerName(MushafFace.header(surah: $0), size: 12) == nil }
        #expect(missing.isEmpty, "surahs with no name for their banner: \(missing)")
    }

    @Test func theFrameStretchesWithoutABreakInItsCartouche() throws {
        let rect = CGRect(x: 0, y: 0, width: 600, height: 48)
        let context = try #require(CGContext(
            data: nil, width: Int(rect.width), height: Int(rect.height), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
        ))
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(rect)
        SurahFrame.warsh.stroke(in: rect, on: context, ink: CGColor(gray: 0, alpha: 1))
        let image = try #require(context.makeImage())
        let pixels = try #require(image.dataProvider?.data as Data?)
        let inked = { (column: Int) in
            (0 ..< image.height).filter { pixels[$0 * image.bytesPerRow + column] < 128 }.count
        }
        #expect(inked(300) == 2, "the cartouche's two borders break where it is stretched")
        #expect(inked(300) == inked(200), "the cartouche's borders change where it is stretched")
    }
}
