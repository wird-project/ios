import SwiftUI

/// What the end box stands on.
enum EndBoxFoot {
    /// The screen's edge, over the home indicator's room.
    case screen
    /// The bar that Page has at its foot.
    case bar

    /// The room under the box.
    var room: CGFloat {
        switch self {
        case .screen: 26
        case .bar: 12
        }
    }
}

extension View {
    /// The end box at the foot, on the ground again so that no words are seen through it.
    func endBox(
        _ isShown: Bool, height: Binding<CGFloat>, on foot: EndBoxFoot, ground: Backdrop,
        @ViewBuilder box: @escaping () -> some View
    ) -> some View {
        modifier(EndBoxPlace(isShown: isShown, height: height, foot: foot, ground: ground, box: box))
    }
}

private struct EndBoxPlace<Box: View>: ViewModifier {
    let isShown: Bool
    @Binding var height: CGFloat
    let foot: EndBoxFoot
    let ground: Backdrop
    /// Worked out only while it is shown.
    @ViewBuilder let box: () -> Box

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.overlay {
            ZStack {
                if isShown {
                    box()
                        // A touch beside its buttons is the box's, and not the page's under it.
                        .contentShape(.rect(cornerRadius: Corner.pictureBox))
                        .onGeometryChange(for: CGFloat.self, of: \.size.height) { height = $0 }
                        .padding(.horizontal, 16)
                        .padding(.bottom, foot.room)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                        .background {
                            ground
                                .mask(alignment: .bottom) {
                                    RoundedRectangle(cornerRadius: Corner.pictureBox)
                                        .frame(height: height)
                                        .padding(.horizontal, 16)
                                        .padding(.bottom, foot.room)
                                }
                                .allowsHitTesting(false)
                        }
                        .ignoresSafeArea(edges: foot == .screen ? .bottom : [])
                        .transition(reduceMotion ? .opacity : .offset(y: 24).combined(with: .opacity))
                }
            }
            .animation(.progress, value: isShown)
        }
    }
}
