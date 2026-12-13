import SwiftUI

/// The window a Program wears, from the design's own list.
struct ProgramPicture {
    let window: Image
    /// The strip of the window behind the words at its top, blurred.
    let capsule: Image
    let cover: Image
    /// The view alone, blurred for a wide card and for a chip.
    let ground: Image
    let chip: Image
    let reading: Image
    let solid: Color
    /// The name of a picture the app carries; a photo has none.
    let name: String?

    init(named name: String) {
        window = Image(decorative: "window-\(name)")
        capsule = Image(decorative: "capsule-\(name)")
        cover = Image(decorative: "cover-\(name)")
        ground = Image(decorative: "ground-\(name)")
        chip = Image(decorative: "chip-\(name)")
        reading = Image(decorative: "reading-\(name)")
        solid = Color("solid-\(name)")
        self.name = name
    }

    /// A photo the reader gave, by its parts.
    init(_ photo: PhotoParts) {
        (window, capsule, cover) = (Image(photo.window), Image(photo.capsule), Image(photo.cover))
        ground = Image(photo.view)
        (chip, reading) = (ground, ground)
        solid = photo.solid
        name = nil
    }

    /// What is chosen when a Program wears the reader's photo.
    static let photo = "photo"

    static let forTheReadersOwn = "the-spring"

    /// Every picture, by the hour it shows.
    static let byTheHour = [
        "dunes-before-the-sun", "orchard-in-dew", "terraced-sunrise", "s-gold", "still-water", "washed-land", "s-go",
        "hillside-in-flower", "herb-garden", "s-sky", "dome-midday", "the-spring", "bread-in-the-shade", "white-town",
        "o-jasmine", "w-gentle-rain", "open-plain", "o-gorge", "dome-afternoon", "w-two-cups", "old-olives",
        "the-walled-garden", "dome-sunset", "w-dates-on-the-sill", "crescent-over-palms", "lamps-in-the-courtyard",
        "dome-nightfall", "w-green-dome", "moon-on-still-water", "w-lamp-still-burning",
    ]
}

private extension Image {
    init(_ image: CGImage) {
        self.init(decorative: image, scale: 1)
    }
}
