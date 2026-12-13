import Foundation
import SwiftUI
import Testing
@testable import Wird
import WirdUI

struct TextSizeTests {
    @Test func theLadderIsIdentityAtZeroSpansTheRangeAndClampsAtBothEnds() {
        for size in DynamicTypeSize.allCases {
            #expect(size.shifted(by: 0) == size)
        }

        #expect(DynamicTypeSize.large.shifted(by: TextSize.range.lowerBound) == .xSmall)
        #expect(DynamicTypeSize.large.shifted(by: TextSize.range.upperBound) == .accessibility5)

        #expect(DynamicTypeSize.xSmall.shifted(by: -1) == .xSmall)
        #expect(DynamicTypeSize.xSmall.shifted(by: -100) == .xSmall)
        #expect(DynamicTypeSize.accessibility5.shifted(by: 1) == .accessibility5)
        #expect(DynamicTypeSize.accessibility5.shifted(by: 100) == .accessibility5)
    }
}
