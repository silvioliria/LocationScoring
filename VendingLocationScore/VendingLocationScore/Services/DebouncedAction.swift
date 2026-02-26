import Foundation

/// Runs an action after a delay; repeated calls reset the delay. Use for auto-save or other
/// coalesced work to avoid running too often (e.g. on every keystroke).
///
/// - Schedule: call `schedule(action:)` on each change; the action runs after the interval
///   with no further calls. Each new call cancels the previous schedule.
/// - Flush: call `flush()` to run any pending action immediately (e.g. on view disappear).
@MainActor
final class DebouncedAction {
    private let interval: TimeInterval
    private var task: Task<Void, Never>?
    private var pendingAction: (@Sendable () async -> Void)?

    init(interval: TimeInterval) {
        self.interval = interval
    }

    /// Schedules the action to run after the interval. Cancels any previously scheduled run.
    func schedule(action: @escaping @Sendable () async -> Void) {
        task?.cancel()
        pendingAction = action
        let intervalNanoseconds = UInt64(interval * 1_000_000_000)
        task = Task { @MainActor in
            try? await Task.sleep(nanoseconds: intervalNanoseconds)
            guard !Task.isCancelled else { return }
            let action = pendingAction
            pendingAction = nil
            await action?()
        }
    }

    /// Runs any pending action immediately and cancels the scheduled run.
    func flush() async {
        task?.cancel()
        task = nil
        if let action = pendingAction {
            pendingAction = nil
            await action()
        }
    }
}
