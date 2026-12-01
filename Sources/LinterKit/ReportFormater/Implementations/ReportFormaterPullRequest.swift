import Foundation
import Path
import ReportKit
import ReportKitCI

/// Adds the report of this command to the report of the job, posts the whole job report on the pull or merge
/// request, then lets the wrapped formater write its own report.
///
/// The job report gathers every `assay` command of the job, so a later command neither replaces the summary
/// comment of an earlier one nor deletes its line comments.
struct ReportFormaterPullRequest: ReportFormater {
    private let wrapped: any ReportFormater
    private let title: String
    private let store: any ReportStore
    private let destinations: [any ReportDestination]
    private let secrets: [String]

    init(
        wrapped: any ReportFormater,
        title: String,
        store: any ReportStore,
        destinations: [any ReportDestination],
        secrets: [String]
    ) {
        self.wrapped = wrapped
        self.title = title
        self.store = store
        self.destinations = destinations
        self.secrets = secrets
    }

    func report(from data: Data, verbose: Bool) throws {
        let diagnostics = try ReportDiagnostics.decode(
            data,
            relativeTo: AbsolutePath.currentWorkingDirectory.pathString
        )
        let status = ReportDiagnostics.status(of: diagnostics)
        let errors = diagnostics.count { $0.severity == .error }
        try store.append(
            CIReportSection(
                title: title,
                status: status,
                blocks: [.status(status, text: "\(errors) errors, \(diagnostics.count - errors) warnings")]
            ),
            diagnostics: diagnostics
        )

        if let report = try store.load() {
            publish(report)
        }

        try wrapped.report(from: data, verbose: verbose)
    }

    // shortcut: blocks until the comments are posted because the commands are synchronous; drop it once
    // `ReportFormater.report` is async.
    private func publish(_ report: CIReport) {
        let destinations = destinations
        let publisher = ReportPublisher(secrets: secrets)
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            for destination in destinations {
                await publisher.register(destination)
            }
            await publisher.publish(report)
            done.signal()
        }
        done.wait()
    }
}
