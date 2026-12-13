import Observation
import WirdDomain
import WirdStore

/// The picture each Program wears: the one the reader chose or their own photo, else the one made for it.
@Observable
final class ProgramPictures {
    @ObservationIgnored private let library: LibraryStore
    /// The pictures made of the reader's photos.
    private var made: [ProgramPhoto: ProgramPicture] = [:]

    init(library: LibraryStore) {
        self.library = library
    }

    func picture(of program: Program) -> ProgramPicture {
        picture(of: program, chosen: library.chosenPictures[program.id], photo: library.photos[program.id])
    }

    /// The picture a Program will wear once its draft is saved.
    func picture(of draft: ProgramDraft) -> ProgramPicture {
        picture(of: draft.program, chosen: draft.picture, photo: draft.photo)
    }

    /// A shipped Program always wears the picture made for it, and one with a photo does until the photo's is made.
    private func picture(of program: Program, chosen: String?, photo: ProgramPhoto?) -> ProgramPicture {
        let name = program.id.shippedID == nil ? chosen : nil
        if name == ProgramPicture.photo, let picture = photo.flatMap({ made[$0] }) {
            return picture
        }
        return ProgramPicture(
            named: name.flatMap { $0 == ProgramPicture.photo ? nil : $0 } ?? made(for: program)
        )
    }

    /// The name of the picture made for a Program: the corpus's, where the app carries it. A copy wears its original's.
    func made(for program: Program) -> String {
        let original = program.sourceID.flatMap { source in library.shippedPrograms.first { $0.id == source } }
        guard let name = (original ?? program).picture, ProgramPicture.byTheHour.contains(name) else {
            return ProgramPicture.forTheReadersOwn
        }
        return name
    }

    /// Makes the pictures of the photos kept, and of each that comes, for as long as it is awaited.
    func follow() async {
        for await photos in Observations({ [library] in
            Set(library.photos.filter { library.chosenPictures[$0.key] == ProgramPicture.photo }.values)
        }) {
            made = made.filter { photos.contains($0.key) }
            for photo in photos {
                await picture(madeOf: photo)
            }
        }
    }

    // shortcut: made again at each launch, keep the parts on the disk if the change of picture is seen at the start.
    @discardableResult func picture(madeOf photo: ProgramPhoto) async -> ProgramPicture? {
        if let picture = made[photo] {
            return picture
        }
        let picture = await PhotoParts.made(of: photo).map(ProgramPicture.init)
        made[photo] = picture
        return picture
    }
}
