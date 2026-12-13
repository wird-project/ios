/// The name of the sūrah a span is in, or of the two it runs between.
public struct SpanName: Equatable, Sendable {
    /// The sūrah it begins in.
    public var start: String
    /// `nil` when the span stays inside one surah — the view draws `start` alone.
    public var end: String?

    public init(start: String, end: String? = nil) {
        self.start = start
        self.end = end
    }
}
