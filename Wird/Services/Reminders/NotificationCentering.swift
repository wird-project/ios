import Foundation
import os
import UserNotifications

protocol NotificationCentering: AnyObject {
    func pendingRequests() async -> [UNNotificationRequest]
    func add(_ request: UNNotificationRequest) async throws
    func removePendingRequests(withIdentifiers identifiers: [String])
    func authorizationStatus() async -> UNAuthorizationStatus
    func requestAuthorization() async -> Bool
}

final class LiveNotificationCenter: NotificationCentering {
    private let center = UNUserNotificationCenter.current()

    func pendingRequests() async -> [UNNotificationRequest] {
        await center.pendingNotificationRequests()
    }

    func add(_ request: UNNotificationRequest) async throws {
        try await center.add(request)
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            Logger.app.error("The permission could not be asked for: \(error.kind, privacy: .public)")
            return false
        }
    }
}

#if DEBUG
    final class RecordingNotificationCenter: NotificationCentering {
        private(set) var requests: [UNNotificationRequest] = []
        private(set) var accepted = 0
        private(set) var removed: [String] = []
        private(set) var asks = 0

        var status: UNAuthorizationStatus = .notDetermined
        var grants = true

        func pendingRequests() async -> [UNNotificationRequest] {
            requests
        }

        func add(_ request: UNNotificationRequest) async throws {
            await Task.yield()
            requests.removeAll { $0.identifier == request.identifier }
            requests.append(request)
            accepted += 1
        }

        func removePendingRequests(withIdentifiers identifiers: [String]) {
            removed.append(contentsOf: identifiers)
            let dropped = Set(identifiers)
            requests.removeAll { dropped.contains($0.identifier) }
        }

        func authorizationStatus() async -> UNAuthorizationStatus {
            status
        }

        func requestAuthorization() async -> Bool {
            asks += 1
            status = grants ? .authorized : .denied
            return grants
        }
    }
#endif
