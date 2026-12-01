import Foundation
import ReportKitPullRequest
import XCTest
@testable import LinterKit

final class PullRequestDestinationsTests: XCTestCase {
    private var eventFile: URL!

    override func setUpWithError() throws {
        eventFile = FileManager.default.temporaryDirectory
            .appendingPathComponent("event-\(UUID().uuidString).json")
        try Data(#"{"action": "opened", "pull_request": {"number": 42}}"#.utf8).write(to: eventFile)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: eventFile)
    }

    func test_github_pull_request_with_token_posts_a_summary_and_line_comments() {
        let destinations = PullRequestDestinations.make(for: .github, environment: [
            "REPORT_TOKEN": "secret",
            "GITHUB_REPOSITORY": "org/repo",
            "GITHUB_API_URL": "https://api.github.com",
            "GITHUB_EVENT_PATH": eventFile.path
        ])

        XCTAssertEqual(destinations.count, 2)
        XCTAssertTrue(destinations.first is PullRequestCommentDestination)
        XCTAssertTrue(destinations.last is InlineDiagnosticsDestination)
    }

    func test_gitlab_merge_request_with_token_posts_a_summary_and_line_comments() {
        let destinations = PullRequestDestinations.make(for: .gitlab, environment: [
            "REPORT_TOKEN": "secret",
            "CI_API_V4_URL": "https://gitlab.com/api/v4",
            "CI_PROJECT_ID": "7",
            "CI_MERGE_REQUEST_IID": "3"
        ])

        XCTAssertEqual(destinations.count, 2)
    }

    func test_posts_nothing_without_token_or_outside_a_pull_request() {
        XCTAssertTrue(PullRequestDestinations.make(for: .github, environment: [
            "GITHUB_REPOSITORY": "org/repo",
            "GITHUB_API_URL": "https://api.github.com",
            "GITHUB_EVENT_PATH": eventFile.path
        ]).isEmpty)
        XCTAssertTrue(PullRequestDestinations.make(for: .github, environment: [
            "REPORT_TOKEN": "secret",
            "GITHUB_REPOSITORY": "org/repo",
            "GITHUB_API_URL": "https://api.github.com"
        ]).isEmpty)
        XCTAssertTrue(PullRequestDestinations.make(for: .gitlab, environment: [
            "REPORT_TOKEN": "secret",
            "CI_API_V4_URL": "https://gitlab.com/api/v4",
            "CI_PROJECT_ID": "7"
        ]).isEmpty)
    }

    func test_reads_the_pull_request_number_of_the_event() throws {
        let push = FileManager.default.temporaryDirectory
            .appendingPathComponent("push-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: push) }
        try Data(#"{"ref": "refs/heads/main"}"#.utf8).write(to: push)

        XCTAssertEqual(PullRequestDestinations.pullRequestNumber(eventPath: eventFile.path), 42)
        XCTAssertNil(PullRequestDestinations.pullRequestNumber(eventPath: push.path))
        XCTAssertNil(PullRequestDestinations.pullRequestNumber(eventPath: nil))
    }
}
