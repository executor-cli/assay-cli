import Foundation
import ReportKit
import ReportKitCI
import XCTest
@testable import LinterKit

final class PullRequestSummaryDestinationTests: XCTestCase {
    func test_deletes_the_previous_summaries_and_posts_a_new_one() async throws {
        let notes = NotesMergeRequestRepositoryMock()
        notes.existing = [
            NotesMergeRequestRepositoryMock.note(id: 1, body: "<!-- executor-report -->\n# old"),
            NotesMergeRequestRepositoryMock.note(id: 2, body: "Looks good to me"),
            NotesMergeRequestRepositoryMock.note(id: 3, body: "<!-- executor-report -->\n# older")
        ]
        let destination = PullRequestSummaryDestination(
            notes: notes,
            number: 25,
            renderer: ReportRendererFactory.make(.markdown)
        )

        try await destination.publish(CIReport(title: "assay"))

        XCTAssertEqual(notes.deleted, [1, 3])
        XCTAssertEqual(notes.created.count, 1)
        XCTAssertTrue(notes.created[0].hasPrefix("<!-- executor-report -->\n# assay"), notes.created[0])
        XCTAssertEqual(notes.listQuery?.sort, "desc")
    }
}
