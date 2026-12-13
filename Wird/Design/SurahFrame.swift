import CoreGraphics
import Foundation
import os

/// The frame the King Fahd Complex prints around a sūrah's name in its Warsh muṣḥaf, as quran-ws traced it. It
/// grows to any width by lengthening its cartouche, so the ornament keeps its shape.
struct SurahFrame: Decodable {
    private struct Stroke: Decodable {
        let width: CGFloat
        let path: String
    }

    private enum Segment {
        case move(CGPoint)
        case line(CGPoint)
        case curve(CGPoint, CGPoint, CGPoint)
        case close
    }

    static let warsh: SurahFrame = {
        do {
            guard let url = Bundle.main.url(forResource: "SurahFrame", withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try JSONDecoder().decode(SurahFrame.self, from: Data(contentsOf: url))
        } catch {
            Logger.app.fault("The sūrahs' frame could not be read: \(error.kind, privacy: .public)")
            return SurahFrame(width: 1, height: 1, strokes: [])
        }
    }()

    private let width: CGFloat
    private let height: CGFloat
    private let strokes: [(width: CGFloat, segments: [Segment])]

    private enum CodingKeys: String, CodingKey {
        case width, height, strokes
    }

    private init(width: CGFloat, height: CGFloat, strokes: [(width: CGFloat, segments: [Segment])]) {
        self.width = width
        self.height = height
        self.strokes = strokes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        width = try container.decode(CGFloat.self, forKey: .width)
        height = try container.decode(CGFloat.self, forKey: .height)
        strokes = try container.decode([Stroke].self, forKey: .strokes).map { ($0.width, Self.segments(of: $0.path)) }
    }

    /// Its lines in `ink`, as tall as `rect` and as wide.
    func stroke(in rect: CGRect, on context: CGContext, ink: CGColor) {
        let scale = rect.height / height
        let stretch = max(0, rect.width - width * scale)
        let cut = width / 2 - 1
        func place(_ point: CGPoint) -> CGPoint {
            let shift = point.x <= cut ? 0 : point.x < width - cut ? stretch / 2 : stretch
            return CGPoint(x: rect.minX + point.x * scale + shift, y: rect.minY + point.y * scale)
        }
        context.saveGState()
        context.setStrokeColor(ink)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        for stroke in strokes {
            for segment in stroke.segments {
                switch segment {
                case let .move(end): context.move(to: place(end))
                case let .line(end): context.addLine(to: place(end))
                case let .curve(one, two, end): context.addCurve(
                        to: place(end),
                        control1: place(one),
                        control2: place(two)
                    )
                case .close: context.closePath()
                }
            }
            context.setLineWidth(stroke.width * scale)
            context.strokePath()
        }
        context.restoreGState()
    }

    private static func segments(of path: String) -> [Segment] {
        var tokens = path.split(separator: " ")[...]
        func point() -> CGPoint {
            let (across, down) = (tokens.popFirst().flatMap(Double.init), tokens.popFirst().flatMap(Double.init))
            return CGPoint(x: across ?? 0, y: down ?? 0)
        }
        var segments: [Segment] = []
        while let command = tokens.popFirst() {
            switch command {
            case "M": segments.append(.move(point()))
            case "L": segments.append(.line(point()))
            case "C": segments.append(.curve(point(), point(), point()))
            default: segments.append(.close)
            }
        }
        return segments
    }
}
