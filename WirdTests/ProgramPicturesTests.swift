import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Wird
import WirdDomain
import WirdStore

/// The picture a Program wears.
@MainActor
struct ProgramPicturesTests {
    private let app = AppModels.bundledPreview(language: .english)
    private let pictures: ProgramPictures
    private let shipped: Program

    init() throws {
        pictures = ProgramPictures(library: app.stores.library)
        shipped = try #require(app.stores.library.shippedPrograms.first)
    }

    private var library: LibraryStore { app.stores.library }

    private static let jpeg = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30))
        .jpegData(withCompressionQuality: 0.8) { $0.fill(CGRect(x: 0, y: 0, width: 40, height: 30)) }

    private static func photo(_ data: Data = jpeg) -> ProgramPhoto {
        ProgramPhoto(data: data, crop: CGRect(x: 0.1, y: 0, width: 0.75, height: 1))
    }

    private func copy() throws -> Program {
        let id = try #require(library.keep(
            library.draft(copying: shipped, named: "Mine"), in: Locale(identifier: "en")
        ))
        return try #require(library.ownPrograms.first { $0.id == id })
    }

    @Test func aShippedProgramKeepsThePictureMadeForItAndItsCopyWearsIt() throws {
        let made = pictures.picture(of: shipped).name
        #expect(made == shipped.picture && made != ProgramPicture.forTheReadersOwn)
        library.choosePicture("dome-sunset", for: shipped.id)
        #expect(pictures.picture(of: shipped).name == made)

        let copy = try copy()
        #expect(pictures.picture(of: copy).name == made)
        library.choosePicture("dome-sunset", for: copy.id)
        #expect(pictures.picture(of: copy).name == "dome-sunset" && made != "dome-sunset")
        library.deleteProgram(copy.id)
        #expect(library.chosenPictures[copy.id] == nil)
    }

    @Test func aPictureTheAppDoesNotCarryGivesWayToTheReadersOwn() {
        let program = Program(
            id: .shipped(1), position: 1, name: nil, arabicName: nil, picture: "not-in-the-app", schedule: nil,
            practices: []
        )
        #expect(pictures.picture(of: program).name == ProgramPicture.forTheReadersOwn)
    }

    @Test func aPhotoIsWornOnceItsPictureIsMadeAndElseThePictureMadeForTheProgram() async throws {
        let copy = try copy(), made = pictures.picture(of: copy).name
        library.keepPhoto(Self.photo(), for: copy.id)
        await pictures.picture(madeOf: Self.photo())
        #expect(pictures.picture(of: copy).name == made, "a photo kept and not chosen")
        library.choosePicture(ProgramPicture.photo, for: copy.id)
        #expect(pictures.picture(of: copy).name == nil)

        let broken = Self.photo(Data([1, 2, 3]))
        #expect(await pictures.picture(madeOf: broken) == nil)
        library.keepPhoto(broken, for: copy.id)
        #expect(pictures.picture(of: copy).name == made)
    }

    @Test func thePhotosKeptAreMadeAsTheAppOpensAndEachThatComesAfter() async throws {
        let (first, second) = try (copy(), copy())
        library.keepPhoto(Self.photo(), for: first.id)
        library.choosePicture(ProgramPicture.photo, for: first.id)
        let following = Task { await pictures.follow() }
        defer { following.cancel() }
        #expect(try await comes { pictures.picture(of: first).name == nil })

        let other = Self.photo(try #require(UIImage(systemName: "sun.max")?.jpegData(compressionQuality: 1)))
        library.keepPhoto(other, for: second.id)
        library.choosePicture(ProgramPicture.photo, for: second.id)
        #expect(try await comes { pictures.picture(of: second).name == nil })
        #expect(pictures.picture(of: first).name == nil)
    }

    @Test func aLargePhotoIsTakenInUprightAndSmall() async throws {
        let size = CGSize(width: 3000, height: 1000)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let wide = UIGraphicsImageRenderer(size: size, format: format)
            .image { $0.fill(CGRect(origin: .zero, size: size)) }
        let turned = UIImage(cgImage: try #require(wide.cgImage), scale: 1, orientation: .right)
        let data = try #require(turned.jpegData(compressionQuality: 0.8))
        let small = try #require(await SmallPhoto.made(of: data))
        #expect(small.image.size.height == 2048 && small.image.size.width < 700)
        #expect(UIImage(data: small.data)?.size == small.image.size)
        #expect(await SmallPhoto.made(of: Data([1, 2, 3])) == nil)
    }

    @Test func aDraftShowsThePictureItIsGivenAndTheProgramDoesNotYet() async throws {
        let copy = try copy(), made = pictures.picture(of: copy).name
        var draft = try #require(library.draft(of: copy.id))
        draft.picture = "dome-sunset"
        #expect(pictures.picture(of: draft).name == "dome-sunset" && pictures.picture(of: copy).name == made)
        (draft.picture, draft.photo) = (ProgramPicture.photo, Self.photo())
        await pictures.picture(madeOf: Self.photo())
        #expect(pictures.picture(of: draft).name == nil && pictures.picture(of: copy).name == made)
    }
}
