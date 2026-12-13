import SwiftUI

/// The reading's text size: steps up or down from the one the reader chose for the phone.
public enum TextSize {
    /// The steps Settings offers.
    public static let range = -3 ... 8
    /// The phone's own size.
    public static let system = 0
}

public extension DynamicTypeSize {
    /// The size this many steps away, or the last one on that side.
    func shifted(by steps: Int) -> DynamicTypeSize {
        let ladder = DynamicTypeSize.allCases
        guard let start = ladder.firstIndex(of: self) else { return self }
        let target = min(max(start + steps, 0), ladder.count - 1)
        return ladder[target]
    }
}

public extension View {
    /// The view at the size the reader chose for the reading.
    func readingTextSize() -> some View {
        modifier(ReadingTextSize())
    }
}

private struct ReadingTextSize: ViewModifier {
    @AppStorage(SettingKey.textSize) private var steps = TextSize.system
    @Environment(\.dynamicTypeSize) private var inherited

    func body(content: Content) -> some View {
        content.dynamicTypeSize(inherited.shifted(by: steps))
    }
}
