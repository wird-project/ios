import SwiftUI
import UIKit
import WirdDomain
import WirdUI

/// Themes & Settings as the reading screen and the muṣḥaf both open it. It opens whole, and a ground chosen drops it to
/// the views, the grounds and the brightness, so that the page is seen.
struct ThemesSheet<Rows: View>: View {
    @Binding var mode: ReadingMode
    @Binding var ground: ReadingGround
    let choices: [ReadingGround]
    /// What «Picture» shows.
    var programPicture: ProgramPicture?
    @ViewBuilder let rows: Rows

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControl
    @State private var isSmall = false
    @State private var whole: CGFloat = 600
    @State private var head: CGFloat = 66
    @State private var first: CGFloat = 174

    var body: some View {
        ScrollViewReader { form(scrolledBy: $0) }
            .safeAreaBar(edge: .top) { header }
            .background { OutsideTouch { dismiss() } }
            .presentationDetents([.height(small), .height(whole)], selection: detent)
            .presentationBackgroundInteraction(.enabled)
            .presentationDragIndicator(.visible)
    }

    private func form(scrolledBy scroll: ScrollViewProxy) -> some View {
        Form {
            Section {
                VStack(spacing: 16) {
                    ViewPicker(mode: $mode).padding(.horizontal, 16)
                    GroundsRow(ground: $ground, choices: choices, programPicture: programPicture) { drop(scroll) }
                    BrightnessSlider().padding(.horizontal, 16)
                }
                .id(Self.head)
                .onGeometryChange(for: CGFloat.self, of: \.size.height) { first = $0 }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
            }
            .listSectionMargins(.horizontal, 0)
            rows
        }
        .scrollContentBackground(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .listSectionSpacing(16)
        .contentMargins(.top, 8, for: .scrollContent)
        .tint(.accentColor)
        .onScrollGeometryChange(for: CGFloat.self) {
            $0.contentSize.height + $0.contentInsets.top
        } action: { _, new in
            if new > 200 {
                whole = new
            }
        }
    }

    private static var head: String { "head" }

    /// The system adds the room of the home indicator.
    private var small: CGFloat { head + 4 + first }

    private var detent: Binding<PresentationDetent> {
        Binding { .height(isSmall ? small : whole) } set: { isSmall = $0 == .height(small) }
    }

    /// The drop is for the eye, and would hide the rest from whoever hears the sheet.
    private func drop(_ scroll: ScrollViewProxy) {
        guard !voiceOver, !switchControl else { return }
        isSmall = true
        scroll.scrollTo(Self.head, anchor: .top)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button("Close", systemImage: "xmark") { dismiss() }
                .labelStyle(CloseLabel())
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .tint(.primary)
            Text("Themes & Settings")
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 4)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { head = $0 }
    }
}

private struct CloseLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        Label(configuration)
            .labelStyle(.iconOnly)
            .font(.title3)
            .frame(width: 30, height: 30)
            .dynamicTypeSize(...DynamicTypeSize.large)
            .accessibilityShowsLargeContentViewer()
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        @Previewable @State var mode = ReadingMode.lines
        @Previewable @State var ground = ReadingGround.plain
        Color.clear.sheet(isPresented: .constant(true)) {
            ThemesSheet(mode: $mode, ground: $ground, choices: ReadingGround.ofTheReadingScreen) {
                TextSection(arabic: .constant(true), translation: .constant(true), transliteration: .constant(false))
            }
            .models(SampleApp.english)
        }
    }
#endif
