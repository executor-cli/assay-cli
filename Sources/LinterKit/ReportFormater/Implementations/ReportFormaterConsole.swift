import CascadeKit
import Foundation
import Path
import ReportKit

struct ReportFormaterConsole: ReportFormater {
    @Dependency(\.printer)
    private var printer: any Printer

    private let title: String
    private let renderer: any ReportRenderer

    init(title: String = "Lint", renderer: any ReportRenderer = ReportRendererFactory.make(.console)) {
        self.title = title
        self.renderer = renderer
    }

    func report(from data: Data, verbose: Bool) throws {
        let diagnostics = try ReportDiagnostics.decode(
            data,
            relativeTo: AbsolutePath.currentWorkingDirectory.pathString
        )
        printer.print(renderer.render(ReportDiagnostics.consoleBlocks(
            title: title,
            diagnostics: diagnostics
        )))
    }
}
