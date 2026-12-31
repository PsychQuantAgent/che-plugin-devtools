#if os(macOS)
import Observation
import OSLog
import Sparkle

/// Looks for a new version once a day and tells the user. Nothing is installed until the user agrees.
///
/// Keep one instance for as long as the app runs.
@MainActor
@Observable
final class AppUpdater: NSObject {
    /// False while a check is running, and when the updater could not start.
    private(set) var canCheck = false

    @ObservationIgnored private let finishWork: (@MainActor () async -> Void)?
    @ObservationIgnored private let userDriver: any SPUUserDriver
    @ObservationIgnored private var observation: NSKeyValueObservation?
    @ObservationIgnored private lazy var updater = SPUUpdater(
        hostBundle: .main, applicationBundle: .main, userDriver: userDriver, delegate: self
    )

    /// - Parameters:
    ///   - finishWork: What has to end before the app restarts into the new version, such as closing a connection. The app
    ///     quits when it returns, so it needs a time limit of its own. It is not called when the user quits the app after
    ///     agreeing to install: what every quit needs belongs in `applicationShouldTerminate`.
    ///   - userDriver: Sparkle's own windows, unless a test presses the buttons.
    init(finishWork: (@MainActor () async -> Void)? = nil, userDriver: (any SPUUserDriver)? = nil) {
        self.finishWork = finishWork
        self.userDriver = userDriver ?? SPUStandardUserDriver(hostBundle: .main, delegate: nil)
        super.init()
        do {
            try updater.start()
        } catch {
            // A mistake in the settings of the app. Users can do nothing about it.
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "AppUpdater", category: "update")
                .fault("The updater did not start: \(error.localizedDescription, privacy: .public)")
            return
        }
        observation = updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] _, change in
            let canCheck = change.newValue ?? false
            MainActor.assumeIsolated { self?.canCheck = canCheck }
        }
    }

    /// The user asked. Also tells them when there is nothing new or the check failed.
    func check() { updater.checkForUpdates() }
}

extension AppUpdater: SPUUpdaterDelegate {
    func updater(
        _ updater: SPUUpdater, shouldPostponeRelaunchForUpdate item: SUAppcastItem,
        untilInvokingBlock installHandler: @escaping () -> Void
    ) -> Bool {
        guard let finishWork else { return false }
        Task {
            await finishWork()
            installHandler()
        }
        return true
    }
}
#endif
