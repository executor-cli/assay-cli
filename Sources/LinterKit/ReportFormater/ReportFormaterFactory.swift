import AppCore
import Foundation
import Path
import ReportKitCI

public struct ReportFormaterFactory: Sendable {
    public init() {}

    /// - Parameters:
    ///   - title: The title of the console table and of the GitHub Actions job summary.
    ///   - environment: Read to detect the CI. On GitHub Actions the report is also added to the job summary.
    ///     With `REPORT_TOKEN`, on a pull or merge request, it is also posted there as comments.
    public func build(
        from type: LinterType,
        title: String = "Lint",
        runnerName: String? = nil,
        fileName: String = .codeQualityReportFileName,
        reportsPath: AbsolutePath = .currentWorkingDirectory,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> any ReportFormater {
        let formater: any ReportFormater = switch type {
        case .console:
            ReportFormaterConsole(title: title)
        case .json:
            ReportFormaterJson(
                runnerName: runnerName,
                fileName: fileName,
                outputURL: reportsPath
            )
        case .codeQuality:
            ReportFormaterCodeQuality(
                runnerName: runnerName,
                fileName: fileName,
                outputURL: reportsPath
            )
        }

        guard let provider = CIProvider.detect(in: environment) else { return formater }

        let destinations = PullRequestDestinations.make(for: provider, environment: environment)
        let withPullRequest: any ReportFormater = destinations.isEmpty ? formater : ReportFormaterPullRequest(
            wrapped: formater,
            title: title,
            store: ReportStoreFactory.make(fileURL: jobReportURL(environment: environment), title: "assay"),
            destinations: destinations,
            secrets: [environment[PullRequestDestinations.tokenKey] ?? ""]
        )

        guard provider == .github else { return withPullRequest }

        return ReportFormaterGitHubSummary(wrapped: withPullRequest, title: title, environment: environment)
    }

    /// One file per CI job, outside the checkout, so the commands of a job share it and other jobs don't.
    private func jobReportURL(environment: [String: String]) -> URL {
        let job = [environment["GITHUB_RUN_ID"], environment["GITHUB_JOB"], environment["CI_JOB_ID"]]
            .compactMap { $0 }
            .joined(separator: "-")
        return FileManager.default.temporaryDirectory.appendingPathComponent("assay-report-\(job).json")
    }
}
