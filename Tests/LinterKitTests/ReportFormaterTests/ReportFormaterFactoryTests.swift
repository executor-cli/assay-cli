//
//  ReportFormaterFactoryTests.swift
//  executor
//
//  Created by unit tests
//
import CascadeKit
import XCTest
@testable import LinterKit

final class ReportFormaterFactoryTests: XCTestCase {
    // MARK: - Tests

    func test_factory_creates_console_formatter_for_console_type() {
        // GIVEN
        let type = LinterType.console

        // WHEN
        let formatter = withDependencies {
            $0.printer = PrinterMock()
        } operation: {
            ReportFormaterFactory().build(from: type, environment: [:])
        }

        // THEN
        XCTAssertTrue(formatter is ReportFormaterConsole)
    }

    func test_factory_creates_json_formatter_for_json_type() {
        // GIVEN
        let type = LinterType.json
        let printerMock = PrinterMock()

        // WHEN
        let formatter = withDependencies {
            $0.printer = printerMock
        } operation: {
            ReportFormaterFactory().build(from: type, environment: [:])
        }

        // THEN
        XCTAssertTrue(formatter is ReportFormaterJson)
    }

    func test_factory_creates_code_quality_formatter_for_codeQuality_type() {
        // GIVEN
        let type = LinterType.codeQuality
        let printerMock = PrinterMock()

        // WHEN
        let formatter = withDependencies {
            $0.printer = printerMock
        } operation: {
            ReportFormaterFactory().build(from: type, environment: [:])
        }

        // THEN
        XCTAssertTrue(formatter is ReportFormaterCodeQuality)
    }

    func test_factory_creates_instances_for_all_types() {
        // GIVEN
        let types: [LinterType] = [.console, .json, .codeQuality]
        let printerMock = PrinterMock()

        // WHEN & THEN
        for type in types {
            let formatter = withDependencies {
                $0.printer = printerMock
            } operation: {
                ReportFormaterFactory().build(from: type, environment: [:])
            }

            // Verify formatter was created for each type
            XCTAssertNotNil(formatter)
        }
    }

    func test_factory_adds_the_github_summary_on_github_actions() {
        let formatter = withDependencies {
            $0.printer = PrinterMock()
        } operation: {
            ReportFormaterFactory().build(from: .codeQuality, environment: ["GITHUB_ACTIONS": "true"])
        }

        XCTAssertTrue(formatter is ReportFormaterGitHubSummary)
    }

    func test_factory_posts_on_the_merge_request_on_gitlab_with_a_token() {
        let formatter = withDependencies {
            $0.printer = PrinterMock()
        } operation: {
            ReportFormaterFactory().build(from: .codeQuality, environment: [
                "GITLAB_CI": "true",
                "REPORT_TOKEN": "secret",
                "CI_API_V4_URL": "https://gitlab.com/api/v4",
                "CI_PROJECT_ID": "7",
                "CI_MERGE_REQUEST_IID": "3",
                "CI_JOB_ID": "1"
            ])
        }

        XCTAssertTrue(formatter is ReportFormaterPullRequest)
    }
}
