import Foundation
import SwiftUI
import Testing
@testable import Wird
import WirdDomain

@MainActor
struct ReadingGroundTests {
    private let reading = ReadingGround.ofTheReadingScreen

    @Test func theRowsHoldWhatEachReaderCanChoose() {
        #expect(reading.count == 36)
        #expect(Set(reading).count == 36)
        #expect(reading.prefix(6).map(\.rawValue) == ["automatic", "plain", "slate", "linen", "sand", "ivory"])
        #expect(ReadingGround.ofTheMushaf.map(\.rawValue) == ["plain", "slate", "linen", "sand", "ivory"])
    }

    @Test func aGroundThatIsNotOfferedGivesWayToTheOther() {
        let free = ReadingGround.ofTheMushaf
        #expect(ReadingGround.colour(.sand).among(free, else: .colour(.linen)) == .colour(.sand))
        #expect(ReadingGround.automatic.among(free, else: .colour(.linen)) == .colour(.linen))
        #expect(ReadingGround.mood(.warm).among(ReadingGround.ofTheQuran, else: .automatic) == .automatic)
    }

    @Test func everyProgramsPictureIsThereOnce() {
        let colours = reading.filter { $0.colour(in: .light, .standard) != nil }
        let pictures = reading.filter { $0.picture(for: nil) != nil }
        #expect(colours.count == 4)
        #expect(pictures.count == ProgramPicture.byTheHour.count)
        #expect(Set(colours).isDisjoint(with: pictures))
    }

    @Test func aKeptGroundIsFoundAgainAndAnUnknownOneIsNone() {
        #expect(reading.allSatisfy { ReadingGround(rawValue: $0.rawValue) == $0 })
        #expect(["plain", "automatic", "fresh", "bright", "warm", "serene"].allSatisfy {
            ReadingGround(rawValue: $0) != nil
        })
        #expect(ReadingGround(rawValue: "a-picture-taken-out") == nil)
    }

    @Test func everyGroundHasANameOfItsOwnInBothLanguages() throws {
        for language in ["en", "ar"] {
            let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
            let words = try #require(Bundle(path: path))
            let names = reading.map { words.localizedString(forKey: $0.name.key, value: "", table: nil) }
            #expect(!names.contains { $0.isEmpty || $0.hasPrefix("ground.") })
            #expect(Set(names).count == reading.count)
        }
    }

    @Test(arguments: ["slate", "linen", "sand", "ivory"])
    func aColoursWordsCanBeRead(_ name: String) throws {
        let ground = try #require(ReadingGround(rawValue: name))
        for phone in [ColorScheme.light, .dark] {
            let colour = try #require(ground.colour(in: phone, .standard))
            #expect(colour.isDark == (phone == .dark || ground == .colour(.slate)))
            #expect(contrast(colour.text, on: colour.page) >= 4.5)
            #expect(contrast(colour.small, on: colour.page) >= 4.5)
            #expect(contrast(colour.text, on: colour.box) >= 4.5)
            #expect(contrast(colour.read, on: colour.page) >= 3)

            let strong = try #require(ground.colour(in: phone, .increased))
            #expect(strong.page == colour.page)
            #expect(strong.text == (colour.isDark ? .white : .black))
            #expect(strong.read == strong.text && strong.small == strong.text)
        }
    }

    private func contrast(_ ink: Color, on page: Color) -> Double {
        let (ink, page) = (ink.resolve(in: EnvironmentValues()), page.resolve(in: EnvironmentValues()))
        func light(_ red: Float, _ green: Float, _ blue: Float) -> Double {
            let parts = [red, green, blue].map { part in
                part <= 0.04045 ? Double(part) / 12.92 : pow((Double(part) + 0.055) / 1.055, 2.4)
            }
            return parts[0] * 0.2126 + parts[1] * 0.7152 + parts[2] * 0.0722
        }
        func seen(_ ink: Float, _ page: Float, _ opacity: Float) -> Float {
            ink * opacity + page * (1 - opacity)
        }
        let words = light(
            seen(ink.red, page.red, ink.opacity), seen(ink.green, page.green, ink.opacity), seen(
                ink.blue,
                page.blue,
                ink.opacity
            )
        )
        let ground = light(page.red, page.green, page.blue)
        return (max(words, ground) + 0.05) / (min(words, ground) + 0.05)
    }
}
