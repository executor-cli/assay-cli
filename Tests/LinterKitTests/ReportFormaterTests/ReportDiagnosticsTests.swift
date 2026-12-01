import Foundation
import ReportKit
import ReportKitCI
import XCTest
@testable import LinterKit

final class ReportDiagnosticsTests: XCTestCase {
    func test_decodes_swiftlint_files_relative_to_the_root() throws {
        let json = """
        [{"character": 1, "file": "/repo/Sources/A.swift", "line": 3, "reason": "Force try",
          "rule_id": "force_try", "severity": "major", "type": "error"},
         {"character": 1, "file": "/elsewhere/B.swift", "line": 4, "reason": "Long line",
          "rule_id": "line_length", "severity": "minor", "type": "warning"}]
        """

        let diagnostics = try ReportDiagnostics.decode(Data(json.utf8), relativeTo: "/repo")

        XCTAssertEqual(diagnostics, [
            ReportDiagnostic(
                severity: .error,
                message: "Force try (force_try)",
                location: ReportLocation(file: "Sources/A.swift", line: 3)
            ),
            ReportDiagnostic(
                severity: .warning,
                message: "Long line (line_length)",
                location: ReportLocation(file: "/elsewhere/B.swift", line: 4)
            )
        ])
    }

    func test_decodes_code_climate_issues() throws {
        let json = """
        [{"check_name": "unused", "description": "unused struct 'Foo'", "engine_name": "periphery",
          "fingerprint": "f", "severity": "minor", "type": "issue",
          "location": {"lines": {"begin": 7, "end": 7}, "path": "Sources/Foo.swift"}}]
        """

        let diagnostics = try ReportDiagnostics.decode(Data(json.utf8), relativeTo: "/repo")

        XCTAssertEqual(diagnostics, [
            ReportDiagnostic(
                severity: .warning,
                message: "unused struct 'Foo' (unused)",
                location: ReportLocation(file: "Sources/Foo.swift", line: 7)
            )
        ])
    }

    func test_status_is_the_worst_severity() {
        let warning = ReportDiagnostic(severity: .warning, message: "w")
        let error = ReportDiagnostic(severity: .error, message: "e")

        XCTAssertEqual(ReportDiagnostics.status(of: []), .passed)
        XCTAssertEqual(ReportDiagnostics.status(of: [warning]), .warning)
        XCTAssertEqual(ReportDiagnostics.status(of: [warning, error]), .failed)
    }
}
