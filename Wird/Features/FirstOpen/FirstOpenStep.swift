/// The steps of the first open in their order, kept so that leaving halfway comes back to the same one.
/// The verse keeps the name the one welcome had, so a first open left there goes on.
enum FirstOpenStep: String, CaseIterable {
    case welcome, wird, choose, lines, place, remind, wait, done

    /// Whether the reader has gone on from the step that says the Qurʾān is downloaded, and how large it is. Apple
    /// wants both before a first download (App Review Guidelines, 4.2.3).
    var allowsDownload: Bool { Self.wird.comes(before: self) }

    func comes(before other: Self) -> Bool {
        Self.allCases.firstIndex(of: self)! < Self.allCases.firstIndex(of: other)!
    }

    /// The steps the reader came through: nothing chosen passes the place and the reminders, location refused or
    /// nothing with a time the reminders.
    func earlier(choosing: Bool, reminding: Bool) -> [Self] {
        Self.allCases.filter {
            $0.comes(before: self) && ($0 != .place || choosing) && ($0 != .remind || reminding) && $0 != .wait
        }
    }
}
