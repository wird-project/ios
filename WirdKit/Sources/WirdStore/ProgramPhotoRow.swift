import CoreGraphics
import Foundation
import SwiftData
import WirdDomain

@Model
final class ProgramPhotoRow {
    var programCode: String = ""
    @Attribute(.externalStorage) var data: Data?
    var cropX: Double = 0
    var cropY: Double = 0
    var cropWidth: Double = 1
    var cropHeight: Double = 1

    init(programID: ContentID, photo: ProgramPhoto) {
        programCode = programID.identifierToken
        data = photo.data
        cropX = photo.crop.minX
        cropY = photo.crop.minY
        cropWidth = photo.crop.width
        cropHeight = photo.crop.height
    }

    var photo: ProgramPhoto? {
        data.map { ProgramPhoto(data: $0, crop: CGRect(x: cropX, y: cropY, width: cropWidth, height: cropHeight)) }
    }
}
