import CoreGraphics
import Testing
@testable import Wird

struct MoveAndScaleTests {
    @Test func aPhotoAdjustedOpensWhereItWasFramed() {
        let image = CGSize(width: 2048, height: 1365), frame = CGSize(width: 330, height: 440)
        for (scale, offset) in [(1.0, CGSize(width: 120, height: 0)), (2.5, CGSize(width: -200, height: 150))] {
            let crop = MoveAndScale.crop(of: image, frame: frame, scale: scale, offset: offset)
            let framed = MoveAndScale.framing(crop, of: image, frame: frame)
            #expect(abs(framed.scale - scale) < 0.0001)
            #expect(abs(framed.offset.width - offset.width) < 0.01 && abs(framed.offset.height - offset.height) < 0.01)
        }
    }
}
