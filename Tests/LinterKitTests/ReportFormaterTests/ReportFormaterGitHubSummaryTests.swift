import Foundation
import XCTest
@testable import LinterKit

final class ReportFormaterGitHubSummaryTests: XCTestCase {
    func test_appends_a_markdown_report_with_source_links_then_runs_the_wrapped_formater() throws {
        let summary = FileManager.default.temporaryDirectory
            .appendingPathComponent("summary-\(UUID().uuidString).md")
        defer { try? FileManager.default.removeItem(at: summary) }
        let wrapped = ReportFormaterMock()
        let formater = ReportFormaterGitHubSummary(
            wrapped: wrapped,
            title: "SwiftLint",
            environment: [
                "GITHUB_STEP_SUMMARY": summary.path,
                "GITHUB_SERVER_URL": "https://github.com",
                "GITHUB_REPOSITORY": "org/repo",
                "GITHUB_SHA": "abc"
            ]
        )
        let json = """
        [{"character": 1, "file": "Sources/A.swift", "line": 3, "reason": "Force try",
          "rule_id": "force_try", "severity": "major", "type": "error"}]
        """

        try formater.report(from: Data(json.utf8), verbose: false)

        let markdown = try String(contentsOf: summary, encoding: .utf8)
        XCTAssertTrue(markdown.hasPrefix("# SwiftLint\n"), markdown)
        XCTAssertTrue(markdown.contains("https://github.com/org/repo/blob/abc/Sources/A.swift#L3"), markdown)
        XCTAssertTrue(markdown.contains("Force try (force_try)"), markdown)
        XCTAssertEqual(wrapped.reportCallsCount, 1)
    }
}
