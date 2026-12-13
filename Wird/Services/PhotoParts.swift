import CoreImage
import SwiftUI
import WirdDomain

/// The parts of a photo the reader gave, blurred as the windows' were.
nonisolated struct PhotoParts {
    let window: CGImage
    let cover: CGImage
    /// The view alone, blurred.
    let view: CGImage
    /// The strip behind the words at the window's top, blurred.
    let capsule: CGImage
    let solid: Color

    private static let context = CIContext()

    /// Away from the main thread: the first one takes a second.
    @concurrent static func made(of photo: ProgramPhoto) async -> PhotoParts? {
        PhotoParts(photo)
    }

    private init?(_ photo: ProgramPhoto) {
        guard let whole = CIImage(data: photo.data, options: [.applyOrientationProperty: true]) else { return nil }
        let size = whole.extent.size
        let crop = photo.crop
        let shown = whole.cropped(to: CGRect(
            x: whole.extent.minX + crop.minX * size.width, y: whole.extent.minY + (1 - crop.maxY) * size.height,
            width: crop.width * size.width, height: crop.height * size.height
        ))
        let side = min(shown.extent.width, shown.extent.height)
        let square = shown.cropped(to: CGRect(
            x: shown.extent.midX - side / 2, y: shown.extent.midY - side / 2, width: side, height: side
        ))
        let wide = Self.blurred(shown, width: 492)
        let strip = CGRect(x: 0, y: wide.extent.height - 28 - 44, width: 492, height: 44)
        guard let window = Self.image(shown, width: 1040), let cover = Self.image(square, width: 168),
              let view = Self.image(Self.blurred(shown, width: 170), width: 170),
              let capsule = Self.image(wide.cropped(to: strip), width: 492)
        else { return nil }
        (self.window, self.cover, self.view, self.capsule) = (window, cover, view, capsule)
        solid = Self.average(shown)
    }

    private static func scaled(_ image: CIImage, width: CGFloat) -> CIImage {
        let scale = width / image.extent.width
        let moved = image.transformed(by: CGAffineTransform(translationX: -image.extent.minX, y: -image.extent.minY))
        return moved.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    }

    private static func blurred(_ image: CIImage, width: CGFloat) -> CIImage {
        let small = scaled(image, width: width)
        return small.clampedToExtent().applyingGaussianBlur(sigma: width / 14).cropped(to: small.extent)
    }

    private static func image(_ image: CIImage, width: CGFloat) -> CGImage? {
        let small = image.extent.width > width ? scaled(image, width: width) : image
        return context.createCGImage(small, from: small.extent)
    }

    private static func average(_ image: CIImage) -> Color {
        var pixel = [UInt8](repeating: 0, count: 4)
        let mean = image.applyingFilter(
            "CIAreaAverage",
            parameters: [kCIInputExtentKey: CIVector(cgRect: image.extent)]
        )
        context.render(
            mean, toBitmap: &pixel, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8,
            colorSpace: CGColorSpace(name: CGColorSpace.sRGB)
        )
        return Color(red: Double(pixel[0]) / 255, green: Double(pixel[1]) / 255, blue: Double(pixel[2]) / 255)
    }
}
