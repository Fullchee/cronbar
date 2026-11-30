import CronbarCore
import Foundation
import Observation

@MainActor
@Observable
internal final class JobStore {
    internal static let agentsDirectory = FileManager.default.homeDirectoryForCurrentUser
        .appending(path: "Library/LaunchAgents")
    private static let refreshSeconds = 60

    internal private(set) var jobs: [Job] = []
    internal private(set) var actionError: String?

    private let loader = JobLoader(agentsDirectory: JobStore.agentsDirectory, labelPrefix: "com.fullchee.") { label in
        Launchctl.run(["print", "\(JobLoader.userDomain)/\(label)"]).output
    }

    internal var failureCount: Int { jobs.filter(\.state.isFailure).count }

    internal init() {
        Task { [weak self] in
            while let self {
                await refresh()
                try? await Task.sleep(for: .seconds(Self.refreshSeconds))
            }
        }
    }

    internal func refresh() async {
        let jobLoader = loader
        jobs = await Task.detached { jobLoader.load() }.value
    }

    internal func perform(_ action: JobAction, on job: Job) async {
        let arguments = action.launchctlArguments(for: job, domain: JobLoader.userDomain)
        let result = await Task.detached { Launchctl.run(arguments) }.value
        actionError =
            result.status == 0
            ? nil
            : "\(job.label): launchctl \(arguments[0]) failed (\(result.status))"
        await refresh()
    }

    deinit {
        // Nothing to release: the refresh task holds self weakly and stops once self is gone.
    }
}
