import BackgroundTasks
import Foundation
import os

/// The reminders set again while the app is not used: iOS holds 64 at most, so the later ones wait for this.
enum BackgroundRefresh {
    /// `Info.plist` permits the same one: iOS refuses any other.
    nonisolated static let identifier = Bundle.appIdentifier + ".refresh"

    private nonisolated static let interval: TimeInterval = 6 * 3600

    static func register(rebuild: @escaping @MainActor () async -> Void) {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: .main) { task in
            MainActor.assumeIsolated {
                let work = Task {
                    await submit()
                    await rebuild()
                    task.setTaskCompleted(success: !Task.isCancelled)
                }
                task.expirationHandler = { work.cancel() }
            }
        }
    }

    @concurrent static func submit() async {
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: interval)
        do {
            try await BGTaskScheduler.shared.submitTaskRequest(request)
        } catch {
            Logger.app.warning("Background refresh was not accepted: \(error.kind, privacy: .public)")
        }
    }
}
