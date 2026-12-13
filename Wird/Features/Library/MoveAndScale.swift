import SwiftUI

/// A photo fitted to a window's shape: moved and scaled by the fingers, made larger and back by a double-tap, or by
/// controls that VoiceOver, Voice Control and Switch Control find. It is drawn left to right in every language: it is
/// the reader's own picture.
struct MoveAndScale: View {
    let image: UIImage
    /// Where an adjusted photo was framed before.
    var crop: CGRect?
    let choose: (CGRect) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var scale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag: CGSize = .zero
    @State private var frameSize = CGSize(width: 3, height: 4)

    private static let largest: CGFloat = 4
    private static let step: CGFloat = 1.25

    var body: some View {
        VStack(spacing: 0) {
            Text("Move and Scale")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.vertical, 20)
                .accessibilityAddTraits(.isHeader)
            GeometryReader { space in
                let frame = Self.frame(in: space.size)
                let shown = shownSize(in: frame.size, scale: currentScale)
                let place = clamped(current, shown: shown, frame: frame.size)
                ZStack {
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: shown.width, height: shown.height)
                        .offset(place)
                    Rectangle()
                        .fill(.black.opacity(0.5))
                        .reverseMask {
                            RoundedRectangle(cornerRadius: Corner.tile).frame(width: frame.width, height: frame.height)
                        }
                }
                .frame(width: space.size.width, height: space.size.height)
                .clipped()
                .contentShape(.rect)
                .environment(\.layoutDirection, .leftToRight)
                .gesture(
                    DragGesture().updating($drag) { value, state, _ in state = value.translation }
                        .onEnded { value in
                            offset = clamped(offset + value.translation, shown: shown, frame: frame.size)
                        }
                        .simultaneously(with: MagnifyGesture().updating($pinch) { value, state, _ in
                            state = value.magnification
                        }
                        .onEnded { value in resize(to: scale * value.magnification, in: frame.size) })
                )
                .onTapGesture(count: 2) {
                    withAnimation(reduceMotion ? nil : .smooth) { resize(to: scale > 1 ? 1 : 2, in: frame.size) }
                }
                .accessibilityElement()
                .accessibilityLabel(Text("Your Photo"))
                .accessibilityChildren { controls(shown: shown, frame: frame.size) }
                .onChange(of: frame.size, initial: true) {
                    if let crop, frameSize != frame.size {
                        let framed = Self.framing(crop, of: image.size, frame: frame.size)
                        scale = framed.scale
                        offset = clamped(
                            framed.offset,
                            shown: shownSize(in: frame.size, scale: scale),
                            frame: frame.size
                        )
                    }
                    frameSize = frame.size
                }
            }
            HStack {
                Button("Cancel") { dismiss() }
                Spacer()
                Button("Choose") {
                    choose(Self.crop(of: image.size, frame: frameSize, scale: scale, offset: offset))
                    dismiss()
                }
                .fontWeight(.semibold)
            }
            .foregroundStyle(.white)
            .padding(EdgeInsets(top: 20, leading: 20, bottom: 12, trailing: 20))
        }
        .background(.black)
    }

    /// The size by two buttons, and the place by a stop for each way the photo is longer than its window.
    @ViewBuilder private func controls(shown: CGSize, frame: CGSize) -> some View {
        let size = Double(scale).formatted(.percent.precision(.fractionLength(0)).locale(locale))
        VStack {
            Button("Smaller") { resize(to: scale / Self.step, in: frame) }.disabled(scale == 1)
            Button("Larger") { resize(to: scale * Self.step, in: frame) }.disabled(scale == Self.largest)
        }
        .accessibilityValue(size)
        if shown.width > frame.width + 1 {
            Slider(value: place(\.width, shown: shown, frame: frame), in: 0 ... 1, step: 0.1) {
                Text("Place, left to right")
            }
        }
        if shown.height > frame.height + 1 {
            Slider(value: place(\.height, shown: shown, frame: frame), in: 0 ... 1, step: 0.1) {
                Text("Place, top to bottom")
            }
        }
    }

    private func resize(to scale: CGFloat, in frame: CGSize) {
        self.scale = Self.bounded(scale)
        offset = clamped(offset, shown: shownSize(in: frame, scale: self.scale), frame: frame)
    }

    /// Which part of the photo the window shows, from 0 at its left or top to 1.
    private func place(_ way: WritableKeyPath<CGSize, CGFloat>, shown: CGSize, frame: CGSize) -> Binding<Double> {
        let room = shown[keyPath: way] - frame[keyPath: way]
        return Binding { 0.5 - offset[keyPath: way] / room } set: { offset[keyPath: way] = (0.5 - $0) * room }
    }

    private var currentScale: CGFloat { Self.bounded(scale * pinch) }
    private var current: CGSize { offset + drag }

    /// The window's shape, as wide as the screen leaves room for.
    private static func frame(in space: CGSize) -> CGRect {
        let width = min(space.width - 72, space.height * 3 / 4)
        let size = CGSize(width: width, height: width * 4 / 3)
        return CGRect(
            origin: CGPoint(x: (space.width - size.width) / 2, y: (space.height - size.height) / 2),
            size: size
        )
    }

    private static func bounded(_ scale: CGFloat) -> CGFloat {
        min(max(scale, 1), largest)
    }

    /// At a scale of 1 the photo just fills the window.
    private func shownSize(in frame: CGSize, scale: CGFloat) -> CGSize {
        let fill = max(frame.width / image.size.width, frame.height / image.size.height) * scale
        return CGSize(width: image.size.width * fill, height: image.size.height * fill)
    }

    private func clamped(_ offset: CGSize, shown: CGSize, frame: CGSize) -> CGSize {
        let room = CGSize(width: (shown.width - frame.width) / 2, height: (shown.height - frame.height) / 2)
        return CGSize(
            width: min(max(offset.width, -room.width), room.width),
            height: min(max(offset.height, -room.height), room.height)
        )
    }

    /// The scale and offset that frame `crop` again: the reverse of `crop(of:frame:scale:offset:)`.
    static func framing(_ crop: CGRect, of image: CGSize, frame: CGSize) -> (scale: CGFloat, offset: CGSize) {
        let fill = max(frame.width / image.width, frame.height / image.height)
        let scale = bounded(frame.width / crop.width / (image.width * fill))
        let shown = CGSize(width: image.width * fill * scale, height: image.height * fill * scale)
        return (scale, CGSize(
            width: (shown.width - frame.width) / 2 - crop.minX * shown.width,
            height: (shown.height - frame.height) / 2 - crop.minY * shown.height
        ))
    }

    /// The part of the photo inside the window, in fractions of its width and height.
    static func crop(of image: CGSize, frame: CGSize, scale: CGFloat, offset: CGSize) -> CGRect {
        let fill = max(frame.width / image.width, frame.height / image.height) * scale
        let shown = CGSize(width: image.width * fill, height: image.height * fill)
        return CGRect(
            x: ((shown.width - frame.width) / 2 - offset.width) / shown.width,
            y: ((shown.height - frame.height) / 2 - offset.height) / shown.height,
            width: frame.width / shown.width, height: frame.height / shown.height
        )
    }
}

private func + (lhs: CGSize, rhs: CGSize) -> CGSize {
    CGSize(width: lhs.width + rhs.width, height: lhs.height + rhs.height)
}

private extension View {
    func reverseMask(@ViewBuilder _ mask: () -> some View) -> some View {
        self.mask { Rectangle().overlay { mask().blendMode(.destinationOut) }.compositingGroup() }
    }
}
