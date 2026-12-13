import SwiftUI

/// Lines, Scroll and Page, first in the sheet.
struct ViewPicker: View {
    @Binding var mode: ReadingMode

    @Environment(\.self) private var environment

    var body: some View {
        Picker(selection: $mode) {
            ForEach(ReadingMode.allCases, id: \.self) { segment($0).tag($0) }
        } label: { EmptyView() }
            .pickerStyle(.segmented)
            .controlSize(.large)
            .labelsHidden()
    }

    /// The system's control holds a word or a picture, so the symbol and its word are one picture.
    private func segment(_ mode: ReadingMode) -> Image {
        let renderer = ImageRenderer(
            content: Label(mode.name, systemImage: mode.symbol)
                .labelStyle(.titleAndIcon)
                .labelIconToTitleSpacing(6)
                .font(.system(size: 13, weight: .medium))
                .environment(\.self, environment)
        )
        renderer.scale = environment.displayScale
        let name = Text(mode.name)
        guard let picture = renderer.cgImage else { return Image(systemName: mode.symbol) }
        return Image(picture, scale: renderer.scale, label: name).renderingMode(.template)
    }
}
