import Foundation
import ReportKit
import ReportKitCI

/// Turns the linter and dead code reports into ReportKit diagnostics and blocks.
enum ReportDiagnostics {
    /// Decodes either report shape: `[SwiftLintFile]` (console, json) or `[Codeclimate]` (code-quality).
    static func decode(_ data: Data, relativeTo root: String) throws -> [ReportDiagnostic] {
        let decoder = JSONDecoder()
        if let files = try? decoder.decode([SwiftLintFile].self, from: data) {
            return files.map {
                diagnostic(
                    severity: $0.severity,
                    message: "\($0.reason) (\($0.rule_id))",
                    file: $0.file,
                    line: $0.line,
                    root: root
                )
            }
        }

        return try decoder.decode([Codeclimate].self, from: data).map {
            diagnostic(
                severity: $0.severity,
                message: "\($0.description) (\($0.check_name))",
                file: $0.location.path,
                line: $0.location.lines.begin,
                root: root
            )
        }
    }

    static func status(of diagnostics: [ReportDiagnostic]) -> ReportStatus {
        if diagnostics.contains(where: { $0.severity == .error }) { return .failed }
        return diagnostics.isEmpty ? .passed : .warning
    }

    /// Every diagnostic in one table: the console shows them all, unlike `CIReport.blocks` which caps the
    /// rows.
    static func consoleBlocks(title: String, diagnostics: [ReportDiagnostic]) -> [ReportBlock] {
        guard !diagnostics.isEmpty else { return [.status(.passed, text: "\(title): no issues found")] }

        let errors = diagnostics.count { $0.severity == .error }
        let rows: [[ReportCell]] = diagnostics.map {
            [
                ReportCell($0.severity.rawValue),
                ReportCell($0.location.map { "\($0.file):\($0.line)" } ?? ""),
                ReportCell($0.message)
            ]
        }
        return [
            .status(
                status(of: diagnostics),
                text: "\(title): \(errors) errors, \(diagnostics.count - errors) warnings"
            ),
            .table(ReportTable(columns: ["Severity", "Location", "Message"], rows: rows))
        ]
    }

    private static func diagnostic(
        severity: String,
        message: String,
        file: String?,
        line: Int?,
        root: String
    ) -> ReportDiagnostic {
        let isError = ["major", "error"].contains(severity.lowercased())
        let location = file.map { ReportLocation(file: relativePath($0, root: root), line: line ?? 1) }
        return ReportDiagnostic(severity: isError ? .error : .warning, message: message, location: location)
    }

    private static func relativePath(_ path: String, root: String) -> String {
        let prefix = root.hasSuffix("/") ? root : root + "/"
        return path.hasPrefix(prefix) ? String(path.dropFirst(prefix.count)) : path
    }
}
