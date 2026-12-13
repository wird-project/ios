import Foundation
import SwiftData
import WirdDomain

/// The picture the reader chose for a Program, in place of the one made for it.
@Model
final class ChosenPictureRow {
    var programCode: String = ""
    var picture: String = ""

    init(programID: ContentID, picture: String) {
        programCode = programID.identifierToken
        self.picture = picture
    }
}
