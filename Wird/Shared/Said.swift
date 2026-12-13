import WirdDomain

/// How far the reader has come in one sitting.
enum Said: Equatable {
    case notBegun
    case begun(complete: Int, next: Int, total: Int)
    case said

    init(_ sitting: Sitting?, over practices: [Practice], in window: ScheduleWindow?) {
        guard let sitting, !practices.isEmpty else {
            self = .notBegun
            return
        }
        guard !sitting.isSaid(over: practices, in: window),
              let next = sitting.resumeIndex(over: practices)
        else {
            self = .said
            return
        }
        if let window, let reading = practices.first(where: { $0.share != nil }),
           sitting[reading.id].line(of: window.startAt) == nil
        {
            self = .notBegun
            return
        }
        let complete = practices.count { sitting[$0.id].isCompleted }
        self = .begun(complete: complete, next: next + 1, total: practices.count)
    }

    var isBegun: Bool {
        if case .begun = self {
            true
        } else {
            false
        }
    }
}
