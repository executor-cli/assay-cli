import Foundation
import Path
import ReportKit
import ReportKitCI
import ReportKitGitHub

/// Adds the report, as Markdown with links to the source lines, to the GitHub Actions job summary, then lets
/// the wrapped formater write its own report.
struct ReportFormaterGitHubSummary: ReportFormater {
    private let wrapped: any ReportFormater
    private let title: String
    private let environment: [String: String]

    init(wrapped: any ReportFormater, title: String, environment: [String: String]) {
        self.wrapped = wrapped
        self.title = title
        self.environment = environment
    }

    func report(from data: Data, verbose: Bool) throws {
        let diagnostics = try ReportDiagnostics.decode(
            data,
            relativeTo: AbsolutePath.currentWorkingDirectory.pathString
        )
        let report = CIReport(
            title: title,
            status: ReportDiagnostics.status(of: diagnostics),
            diagnostics: diagnostics
        )
        let markdown = ReportRendererFactory.make(
            .markdown,
            environment: environment,
            isTerminal: false,
            linker: GitHubReportFactory.sourceLinker(environment: environment)
        )
        .render(report.blocks)

        // ReportKit's step summary destination is async; the commands are not, and the write is one append.
        if let path = environment["GITHUB_STEP_SUMMARY"], !path.isEmpty {
            try append(markdown + "\n", toFileAt: path)
        }

        try wrapped.report(from: data, verbose: verbose)
    }

    private func append(_ text: String, toFileAt path: String) throws {
        if !FileManager.default.fileExists(atPath: path) {
            FileManager.default.createFile(atPath: path, contents: nil)
        }
        let handle = try FileHandle(forWritingTo: URL(fileURLWithPath: path))
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
    }
}
