import AppCore
import Foundation
import Path

public struct ReportFormaterFactory: Sendable {
    public init() {}

    /// - Parameters:
    ///   - title: The title of the console table and of the GitHub Actions job summary.
    ///   - environment: Read to detect the CI: on GitHub Actions the report is also added to the job summary.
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

        guard CIProvider.detect(in: environment) == .github else { return formater }

        return ReportFormaterGitHubSummary(wrapped: formater, title: title, environment: environment)
    }
}
