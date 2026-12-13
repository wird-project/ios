import Testing
@testable import Wird

/// A step passed over is passed over both ways, and the wait leads back to the last one shown.
struct FirstOpenStepTests {
    @Test func theWaitComesAfterEveryStepShown() {
        #expect(FirstOpenStep.wait.earlier(choosing: true, reminding: true) == [
            .welcome,
            .wird,
            .choose,
            .lines,
            .place,
            .remind,
        ])
        #expect(FirstOpenStep.wait.earlier(choosing: true, reminding: false) == [
            .welcome,
            .wird,
            .choose,
            .lines,
            .place,
        ])
        #expect(FirstOpenStep.wait.earlier(choosing: false, reminding: false) == [.welcome, .wird, .choose, .lines])
    }

    @Test func nothingIsDownloadedBeforeTheStepThatSaysSoIsLeft() {
        #expect(FirstOpenStep.allCases.filter { !$0.allowsDownload } == [.welcome, .wird])
    }

    @Test func aStepLeadsBackOnlyToTheOnesBeforeIt() {
        #expect(FirstOpenStep.welcome.earlier(choosing: true, reminding: true).isEmpty)
        #expect(FirstOpenStep.lines.earlier(choosing: true, reminding: true) == [.welcome, .wird, .choose])
    }
}
