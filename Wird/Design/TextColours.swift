import SwiftUI

/// On the plain page in the light it is the grey that small text can be read in.
nonisolated struct ReadingTextSmall: ShapeStyle {
    static let uncoloured = Color.readable(dark: .white.withAlphaComponent(0.85))

    func resolve(in environment: EnvironmentValues) -> Color {
        environment.groundColour?.small ?? Self.uncoloured
    }
}

extension ShapeStyle where Self == ReadingTextSmall {
    static var readingTextSmall: ReadingTextSmall { ReadingTextSmall() }
}

extension ShapeStyle where Self == Color {
    /// Small grey text that must be read, in a list or a sheet.
    static var readableSecondary: Color { .readable(dark: .secondaryLabel) }
}

nonisolated extension EnvironmentValues {
    /// `nil` on the plain page and on a picture, whose words take the scheme's own colours.
    @Entry var groundColour: GroundColour?
}

extension View {
    /// The three strengths of text take the colours of the page they stand on, or the scheme's own.
    func textColours(on colour: GroundColour?) -> some View {
        foregroundStyle(
            colour.map { AnyShapeStyle($0.text) } ?? AnyShapeStyle(.primary),
            colour.map { AnyShapeStyle($0.small) } ?? AnyShapeStyle(.secondary),
            colour.map { AnyShapeStyle($0.faint) } ?? AnyShapeStyle(.tertiary)
        )
        .environment(\.groundColour, colour)
    }
}

private nonisolated extension Color {
    static func readable(dark: UIColor) -> Color {
        Color(uiColor: UIColor { traits in
            if traits.accessibilityContrast == .high {
                .label
            } else {
                traits.userInterfaceStyle == .dark ? dark : readableGrey
            }
        })
    }
}

private nonisolated let readableGrey = UIColor(Color(hex: 0x6E6E73))

extension Double {
    /// How strong the words before and after the Practice being said are, in white on a picture and in `.primary` on
    /// the page. It is their opacity and not their colour: a text whose colour moves is drawn anew for every frame.
    static let practicePast = 0.25
    static let practiceNext = 0.17

    /// How strong a text is that is done with, or that the reader did not come for, in Scroll.
    static func faded(in contrast: ColorSchemeContrast) -> Double {
        contrast == .increased ? 0.6 : 0.45
    }
}
