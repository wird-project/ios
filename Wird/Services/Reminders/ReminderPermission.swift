import Foundation
import Observation
import UserNotifications

@Observable
final class ReminderPermission {
    enum State {
        case notDetermined, allowed, denied
    }

    private(set) var state: State = .notDetermined

    private let center: any NotificationCentering

    init(center: any NotificationCentering) {
        self.center = center
    }

    func refresh() async {
        state = await Self.reading(center.authorizationStatus())
    }

    @discardableResult
    func askOnce() async -> Bool {
        await refresh()
        guard state == .notDetermined else { return state == .allowed }

        let granted = await center.requestAuthorization()
        state = granted ? .allowed : .denied
        return granted
    }

    private static func reading(_ status: UNAuthorizationStatus) -> State {
        switch status {
        case .notDetermined: .notDetermined
        case .denied: .denied
        default: .allowed
        }
    }
}
