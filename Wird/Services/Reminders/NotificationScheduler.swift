import Foundation
import Observation
import os
import UserNotifications
import WirdDomain
import WirdStore

/// Makes the reminders iPhone holds the ones that were planned, one rebuild at a time.
@Observable
final class NotificationScheduler {
    private(set) var horizon: Date?

    @ObservationIgnored private let center: any NotificationCentering
    @ObservationIgnored private let planner: ReminderPlanner
    /// The last rebuild asked for, which may be over.
    @ObservationIgnored private var inFlight: Task<Void, Never>?

    init(center: any NotificationCentering, sittings: SittingStore) {
        self.center = center
        planner = ReminderPlanner(schedule: ScheduleEvaluator(), sittings: sittings)
    }

    /// The last one stops, then this one rests, reads its inputs and sees what iOS really holds. With no inputs, what
    /// is held stays.
    @discardableResult func rebuild(
        after rest: Duration = .zero, _ inputs: @escaping () async -> ReminderInputs?
    ) -> Task<Void, Never> {
        let last = inFlight
        last?.cancel()
        let task = Task { [weak self] in
            await last?.value
            try? await Task.sleep(for: rest)
            guard !Task.isCancelled, let inputs = await inputs(), !Task.isCancelled else { return }
            await self?.place(inputs)
        }
        inFlight = task
        return task
    }

    private func place(_ inputs: ReminderInputs) async {
        let keys = await center.pendingRequests().compactMap { ReminderKey(identifier: $0.identifier) }
        let held = Set(keys.map(\.identifier))
        let plan = await planner.plan(inputs, over: keys)
        guard !Task.isCancelled else { return }

        let stale = held.subtracting(plan.requests.map(\.identifier))
        if !stale.isEmpty {
            center.removePendingRequests(withIdentifiers: Array(stale))
        }

        for request in plan.requests where !held.contains(request.identifier) {
            guard !Task.isCancelled else { return }
            do {
                try await center.add(request)
            } catch {
                Logger.app.warning("iOS declined a reminder: \(error.kind, privacy: .public)")
            }
        }

        horizon = plan.horizon
    }
}
