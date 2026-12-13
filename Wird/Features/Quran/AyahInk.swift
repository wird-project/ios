import SwiftUI
import UIKit
import WirdDomain

/// One āyah's words, each line drawn by itself: a long āyah in large text is taller than one drawing can be.
final class AyahInk: UIView {
    var ayah: AyatView.Ayah? {
        didSet {
            guard ayah?.isDrawn(as: oldValue) != true else { return }
            frame = (ayah?.bands ?? []).reduce(CGRect.null) { $0.union($1) }
            subviews.forEach { $0.removeFromSuperview() }
            for marks in Dictionary(grouping: ayah?.marks ?? [], by: \.row).values {
                addSubview(LineInk(
                    marks: marks, isFaded: ayah?.isFaded == true, isStopped: ayah?.isStopped == true,
                    isBookmarked: ayah?.isBookmarked == true, found: ayah?.found ?? [],
                    colours: PageInk(on: ayah?.colour), in: frame.origin
                ))
            }
        }
    }

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError()
    }

    /// The whole āyah, and of one taller than the screen the lines about the finger: the system would shrink it to fit.
    func shape(near middle: CGFloat, within height: CGFloat) -> Path {
        var bands = ayah?.bands ?? []
        let lines = (ayah?.marks ?? []).filter { abs($0.frame.midY - middle) < height / 2 }.frame
        if frame.height > 2 * height, !lines.isNull {
            bands = bands.map {
                $0.intersection(CGRect(x: frame.minX, y: lines.minY, width: frame.width, height: lines.height))
            }
            .filter { $0.height > 1 }
        }
        return LiftedLines(lines: bands.map { $0.offsetBy(dx: -frame.minX, dy: -frame.minY) }).path
    }
}

/// One line of an āyah, with the place's line under its end sign when the reader stopped there, a bookmark over it when
/// one keeps the āyah, and the words Search found in the accent, underlined.
private final class LineInk: UIView {
    private let marks: [MushafLayout.Mark]
    private let isFaded: Bool
    private let isStopped: Bool
    private let isBookmarked: Bool
    private let found: Set<Int>
    private let colours: PageInk
    private let room: CGRect

    init(
        marks: [MushafLayout.Mark], isFaded: Bool, isStopped: Bool, isBookmarked: Bool, found: Set<Int>,
        colours: PageInk,
        in origin: CGPoint
    ) {
        self.marks = marks
        self.isFaded = isFaded
        self.isStopped = isStopped
        self.isBookmarked = isBookmarked
        self.found = found
        self.colours = colours
        // Letters and signs reach out of their line.
        let reach = max(12, marks.frame.height * 0.3)
        room = marks.frame.insetBy(dx: -reach, dy: -reach)
        super.init(frame: room.offsetBy(dx: -origin.x, dy: -origin.y))
        isOpaque = false
        registerForTraitChanges([
            UITraitUserInterfaceStyle.self,
            UITraitAccessibilityContrast.self,
        ]) { (ink: LineInk, _) in
            ink.setNeedsDisplay()
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError()
    }

    override func draw(_: CGRect) {
        guard let page = UIGraphicsGetCurrentContext() else { return }
        let ink = isFaded ? colours.read : colours.text
        page.translateBy(x: -room.minX, y: -room.minY)
        let isFound = { (mark: MushafLayout.Mark) in mark.word.map(self.found.contains) == true }
        marks.filter { !isFound($0) }.draw(in: page, ink: ink.cgColor)
        let words = marks.filter(isFound)
        words.draw(in: page, ink: tintColor.cgColor)
        tintColor.setFill()
        for word in words.map(\.frame) {
            UIRectFill(CGRect(x: word.minX, y: word.minY + word.height * 0.9, width: word.width, height: 1.5))
        }
        if isStopped, let sign = marks.last(where: \.isAyahEnd)?.frame {
            ink.setFill()
            let line = CGRect(x: sign.midX - 8, y: sign.minY + sign.height * 0.9, width: 16, height: 3)
            UIBezierPath(roundedRect: line, cornerRadius: 1.5).fill()
        }
        if isBookmarked, let sign = marks.last(where: \.isAyahEnd),
           let ribbon = UIImage(systemName: "bookmark.fill")?.withTintColor(ink, renderingMode: .alwaysOriginal)
        {
            let top = sign.origin.y - CTLineGetImageBounds(sign.line, page).maxY
            ribbon.draw(in: CGRect(x: sign.frame.midX - 4, y: top - 12, width: 8, height: 10))
        }
    }
}

extension [MushafLayout.Mark] {
    var frame: CGRect { map(\.frame).reduce(CGRect.null) { $0.union($1) } }

    func draw(in page: CGContext, ink: CGColor) {
        page.textMatrix = .identity
        for mark in self {
            page.saveGState()
            page.setFillColor(ink)
            // Turned over here and not by the text matrix, which lets a word fall that ends in a sign above its letter.
            page.translateBy(x: mark.origin.x, y: mark.origin.y)
            page.scaleBy(x: 1, y: -1)
            page.textPosition = .zero
            CTLineDraw(mark.line, page)
            page.restoreGState()
        }
    }
}
