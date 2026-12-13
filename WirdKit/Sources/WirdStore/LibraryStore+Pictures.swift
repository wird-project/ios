import Foundation
import SwiftData
import WirdDomain

public extension LibraryStore {
    /// `nil` gives the Program back the picture made for it.
    func choosePicture(_ picture: String?, for programID: ContentID) {
        database.change { try setPicture(picture, for: programID) }
    }

    /// A Program holds one photo; `nil` removes it.
    func keepPhoto(_ photo: ProgramPhoto?, for programID: ContentID) {
        database.change { try setPhoto(photo, for: programID) }
    }
}

extension LibraryStore {
    func followPictures() {
        database.follow(ChosenPictureRow.self) { [weak self] in
            guard let self else { return }
            chosenPictures = try Dictionary(
                database.fetch(FetchDescriptor<ChosenPictureRow>()).compactMap { row in
                    self.database.logger.readID(row.programCode).map { ($0, row.picture) }
                },
                uniquingKeysWith: { _, last in last }
            )
        }
        database.follow(ProgramPhotoRow.self) { [weak self] in
            guard let self else { return }
            photos = try Dictionary(
                database.fetch(FetchDescriptor<ProgramPhotoRow>()).compactMap { row in
                    guard let id = self.database.logger.readID(row.programCode), let photo = row.photo else {
                        return nil
                    }
                    return (id, photo)
                },
                uniquingKeysWith: { _, last in last }
            )
        }
    }

    func setPicture(_ picture: String?, for programID: ContentID) throws {
        let code = programID.identifierToken
        try database.delete(database.fetch(
            FetchDescriptor(predicate: #Predicate<ChosenPictureRow> { $0.programCode == code })
        ))
        if let picture {
            database.insert(ChosenPictureRow(programID: programID, picture: picture))
        }
    }

    func setPhoto(_ photo: ProgramPhoto?, for programID: ContentID) throws {
        let code = programID.identifierToken
        try database.delete(database.fetch(
            FetchDescriptor(predicate: #Predicate<ProgramPhotoRow> { $0.programCode == code })
        ))
        if let photo {
            database.insert(ProgramPhotoRow(programID: programID, photo: photo))
        }
    }
}
