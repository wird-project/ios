import SwiftUI
import WirdDomain

/// What the words being said, or the muṣḥaf's page, stand on, as the reader chose it for each.
enum ReadingGround: Hashable {
    /// The reading's own picture.
    case automatic
    /// The plain page.
    case plain
    case colour(PageColour)
    case mood(Mood)
    /// A Program's picture, by its name.
    case program(String)

    /// Four pictures named by what they feel like.
    enum Mood: String, CaseIterable {
        case fresh, bright, warm, serene

        var picture: String {
            switch self {
            case .fresh: "the-spring"
            case .bright: "white-town"
            case .warm: "w-dates-on-the-sill"
            case .serene: "dome-nightfall"
            }
        }
    }

    /// The Qur'an's read freely, which has no picture.
    static let ofTheMushaf = [plain] + PageColour.allCases.map(colour)
    /// A share's: its Program's picture, or the page.
    static let ofTheQuran = [automatic] + ofTheMushaf
    /// The reading's own picture first, the page, then the pictures by mood and the other Programs' by their hour.
    static let ofTheReadingScreen = ofTheQuran + Mood.allCases.map(mood) + ProgramPicture.byTheHour
        .filter { !Mood.allCases.map(\.picture).contains($0) }
        .map(program)

    var name: LocalizedStringResource {
        switch self {
        case .plain: "Default"
        case .automatic: "reading-themes-settings.picture"
        case .colour, .mood: .init(String.LocalizationValue(rawValue.capitalized))
        case let .program(name): .init(String.LocalizationValue("ground." + name))
        }
    }

    /// This ground where it is one of the choices, and the other where it is not.
    func among(_ choices: [Self], else other: Self) -> Self {
        choices.contains(self) ? self : other
    }

    /// `programPicture` is what Picture shows.
    func picture(for programPicture: ProgramPicture?) -> ProgramPicture? {
        switch self {
        case .automatic: programPicture
        case let .mood(mood): ProgramPicture(named: mood.picture)
        case let .program(name): ProgramPicture(named: name)
        case .plain, .colour: nil
        }
    }

    func colour(in phone: ColorScheme, _ contrast: ColorSchemeContrast) -> GroundColour? {
        guard case let .colour(colour) = self else { return nil }
        return GroundColour(colour, in: phone, contrast)
    }
}

extension ReadingGround: RawRepresentable {
    /// The word it is kept under in the reader's settings.
    var rawValue: String {
        switch self {
        case .automatic: "automatic"
        case .plain: "plain"
        case let .colour(colour): colour.rawValue
        case let .mood(mood): mood.rawValue
        case let .program(name): name
        }
    }

    init?(rawValue: String) {
        guard let ground = Self.ofTheReadingScreen.first(where: { $0.rawValue == rawValue }) else { return nil }
        self = ground
    }
}
