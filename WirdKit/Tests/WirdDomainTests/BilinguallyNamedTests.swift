import Foundation
import Testing
import WirdDomain

struct BilinguallyNamedTests {
    private func program(name: String?, arabicName: String?) -> Program {
        Program(
            id: .shipped(1), position: 1, name: name, arabicName: arabicName,
            schedule: Schedule(resets: .daily, daily: nil), practices: []
        )
    }

    @Test func aThingNamedTwiceAnswersInTheLanguageTheChromeSpeaks() {
        let both = program(name: "Waking", arabicName: "AR")

        #expect(both.display(arabicUI: false)?.text == "Waking")
        #expect(both.display(arabicUI: false)?.isArabic == false)
        #expect(both.display(arabicUI: true)?.text == "AR")
        #expect(both.display(arabicUI: true)?.isArabic == true)
    }

    @Test func aLatinNameAloneStandsInBothChromes() {
        let latinOnly = program(name: "Morning", arabicName: nil)

        #expect(latinOnly.display(arabicUI: false)?.text == "Morning")
        #expect(latinOnly.display(arabicUI: true)?.text == "Morning")
        #expect(latinOnly.display(arabicUI: true)?.isArabic == false)
    }

    @Test func anArabicNameAloneStandsInBothChromes() {
        let arabicOnly = program(name: nil, arabicName: "AR")

        #expect(arabicOnly.display(arabicUI: false)?.text == "AR")
        #expect(arabicOnly.display(arabicUI: false)?.isArabic == true)
        #expect(arabicOnly.display(arabicUI: true)?.text == "AR")
    }

    @Test func oneNameStoredTwiceIsStatedOnceRatherThanFakedAsATranslation() {
        let same = program(name: "AR", arabicName: "AR")

        #expect(same.latinName == nil)
        #expect(same.display(arabicUI: false)?.text == "AR")
        #expect(same.display(arabicUI: false)?.isArabic == true)
    }

    @Test func aThingNoOneNamedOffersNothingToNameItWith() {
        #expect(program(name: nil, arabicName: nil).display(arabicUI: false) == nil)
        #expect(program(name: "", arabicName: "").display(arabicUI: true) == nil)
        #expect(program(name: "", arabicName: "").latinName == nil)
    }
}
