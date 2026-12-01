import Foundation
import ReportKitCI
import XCTest
@testable import LinterKit

final class ReportFormaterPullRequestTests: XCTestCase {
    func test_posts_the_report_of_every_command_of_the_job() throws {
        let storeURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("job-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: storeURL) }
        let store = ReportStoreFactory.make(fileURL: storeURL, title: "assay")
        let destination = ReportDestinationMock()
        let wrapped = ReportFormaterMock()

        for (title, rule) in [("SwiftLint", "force_try"), ("Documentation", "missing_docs")] {
            let json = """
            [{"character": 1, "file": "Sources/A.swift", "line": 3, "reason": "Issue",
              "rule_id": "\(rule)", "severity": "minor", "type": "warning"}]
            """
            try ReportFormaterPullRequest(
                wrapped: wrapped,
                title: title,
                store: store,
                destinations: [destination],
                secrets: ["secret"]
            )
            .report(from: Data(json.utf8), verbose: false)
        }

        let last = try XCTUnwrap(destination.published.last)
        XCTAssertEqual(last.sections.map(\.title), ["SwiftLint", "Documentation"])
        XCTAssertEqual(last.diagnostics.map(\.message), ["Issue (force_try)", "Issue (missing_docs)"])
        XCTAssertEqual(last.status, .warning)
        XCTAssertEqual(wrapped.reportCallsCount, 2)
    }
}

private final class ReportDestinationMock: ReportDestination, @unchecked Sendable {
    let name = "mock"
    private(set) var published: [CIReport] = []

    func publish(_ report: CIReport) async throws {
        published.append(report)
    }
}
