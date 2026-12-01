import CascadeKit
import Foundation
import ReportKit
import XCTest
@testable import LinterKit

final class ReportFormaterConsoleTests: XCTestCase {
    func test_prints_passed_status_when_empty_violations() throws {
        let output = try render("[]")

        XCTAssertEqual(output, "✔ Lint: no issues found\n")
    }

    func test_prints_counts_and_one_table_row_per_violation() throws {
        let output = try render("""
        [
            {"character": 8, "file": "/path/to/file1.swift", "line": 15, "reason": "Missing doc",
             "rule_id": "missing_docs", "severity": "minor", "type": "warning"},
            {"character": 14, "file": "/path/to/file2.swift", "line": 42, "reason": "Force try",
             "rule_id": "force_try", "severity": "major", "type": "error"}
        ]
        """)

        XCTAssertTrue(output.hasPrefix("✖ Lint: 1 errors, 1 warnings\n"), output)
        XCTAssertTrue(output.contains("Severity"), output)
        XCTAssertTrue(output.contains("/path/to/file1.swift:15"), output)
        XCTAssertTrue(output.contains("Missing doc (missing_docs)"), output)
        XCTAssertTrue(output.contains("error     /path/to/file2.swift:42"), output)
    }

    func test_prints_violation_without_file_with_an_empty_location() throws {
        let output = try render("""
        [{"character": null, "file": null, "line": null, "reason": "Missing doc",
          "rule_id": "missing_docs", "severity": "warning", "type": "Documentation"}]
        """)

        XCTAssertTrue(output.contains("Missing doc (missing_docs)"), output)
    }

    func test_throws_on_invalid_json() {
        XCTAssertThrowsError(try render("invalid json"))
        XCTAssertThrowsError(try render("{\"not\": \"an array\"}"))
    }

    private func render(_ json: String) throws -> String {
        let printer = PrinterMock()
        try withDependencies {
            $0.printer = printer
        } operation: {
            try ReportFormaterConsole(renderer: ReportRendererFactory.make(.plain))
                .report(from: Data(json.utf8), verbose: false)
        }
        return printer.printReceivedInvocations.joined()
    }
}
