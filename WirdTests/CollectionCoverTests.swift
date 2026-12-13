import SwiftUI
import Testing
@testable import Wird
import WirdDomain

@MainActor
struct CollectionCoverTests {
    @Test(arguments: [LayoutDirection.leftToRight, .rightToLeft])
    func theSpineStandsWhereTheNamesLanguageBegins(app: LayoutDirection) throws {
        #expect(try spineIsOnTheLeft(name: "My Collection", app: app))
        #expect(try !spineIsOnTheLeft(name: "مجموعتي", app: app))
    }

    /// The spine's edge is the dark one.
    private func spineIsOnTheLeft(name: String, app: LayoutDirection) throws -> Bool {
        let renderer = ImageRenderer(content: CollectionCover(name: name, colour: .parchment).environment(
            \.layoutDirection,
            app
        ))
        var pixels = [UInt8](repeating: 0, count: 115 * 172 * 4)
        let context = try #require(CGContext(
            data: &pixels, width: 115, height: 172, bitsPerComponent: 8, bytesPerRow: 115 * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        renderer.render { _, draw in draw(context) }
        let row = 172 / 2 * 115
        let left = pixels[(row + 3) * 4], right = pixels[(row + 115 - 4) * 4]
        try #require(left != right, "the cover is drawn")
        return left < right
    }
}
