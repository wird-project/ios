import SwiftUI

/// A step of the first open on its window: the words at the foot, scrolling behind Continue.
struct StepPage<Ground: View, Content: View>: View {
    /// At the accessibility sizes the title stands right under the lines, so the next thing to touch shows.
    var startsHigh = true
    /// Given whether a long list darkens it and how tall the words are.
    @ViewBuilder let ground: (_ isShaded: Bool, _ words: CGFloat) -> Ground
    /// Given where the page stands on the screen and whether a long list darkens it.
    @ViewBuilder let content: (_ screen: CGRect, _ isShaded: Bool) -> Content

    @Environment(\.dynamicTypeSize) private var textSize
    @State private var screen = CGRect.zero
    @State private var height: CGFloat = 0
    @State private var room: CGFloat = 0

    var body: some View {
        let isShaded = textSize.isAccessibilitySize || height > room * 0.7
        ScrollView {
            ZStack(alignment: startsHigh && textSize.isAccessibilitySize ? .top : .bottom) {
                Color.clear.containerRelativeFrame(.vertical)
                content(screen, isShaded)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { room = $0 }
        .modifier(StepTop())
        .background { ground(isShaded, height) }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { screen = $0 }
    }
}

extension StepPage where Ground == StepGround {
    /// On a Program's window, the fade behind the words beginning at a share of the screen's height.
    init(
        picture: ProgramPicture, fadeFrom: CGFloat = 220 / 874,
        @ViewBuilder content: @escaping (_ screen: CGRect, _ isShaded: Bool) -> Content
    ) {
        self.init(
            ground: { isShaded, _ in StepGround(picture: picture, fadeFrom: fadeFrom, isShaded: isShaded) },
            content: content
        )
    }
}

/// The window, shaded under the status bar and darkened behind the words.
struct StepGround: View {
    let picture: ProgramPicture
    var fadeFrom: CGFloat = 220 / 874
    /// Words standing high on the window, as a long list does, darken all of it.
    var isShaded = false

    var body: some View {
        GeometryReader { whole in
            ZStack(alignment: .top) {
                Color.clear.overlay { picture.window.resizable().scaledToFill() }.clipped()
                LinearGradient(stops: [
                    .init(color: .clear, location: 0.18), .init(color: .black.opacity(0.66), location: 0.45),
                    .init(color: .black.opacity(0.8), location: 1),
                ], startPoint: .top, endPoint: .bottom)
                    .padding(.top, whole.size.height * fadeFrom)
                LinearGradient(colors: [.black.opacity(0.35), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 120)
                if isShaded {
                    LinearGradient(
                        colors: [.black.opacity(0.45), .black.opacity(0.75)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityIgnoresInvertColors()
        .accessibilityHidden(true)
    }
}

extension View {
    /// Frosted glass: a ground the size of the screen, as it stands behind this place.
    func frost(_ ground: some View, on screen: CGRect) -> some View {
        background {
            GeometryReader { inner in
                let frame = inner.frame(in: .global)
                ground
                    .frame(width: screen.width, height: screen.height)
                    .offset(x: screen.minX - frame.minX, y: screen.minY - frame.minY)
            }
        }
        .clipShape(.rect(cornerRadius: Corner.rows))
    }
}
