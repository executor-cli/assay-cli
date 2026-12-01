import Foundation
import GitProviderModel
import GitProviderNetwork
import ReportKit
import ReportKitCI
import ReportKitPullRequest

/// Posts the report as a new summary comment on the pull or merge request and deletes the summaries of
/// earlier
/// runs, so the latest report is always the last comment.
struct PullRequestSummaryDestination: ReportDestination {
    let name = "pull request comment"
    let notes: any NotesMergeRequestRepository
    let number: Int
    let renderer: any ReportRenderer

    func publish(_ report: CIReport) async throws {
        let marker = PullRequestCommentDestination.marker
        // Newest first: on GitLab the previous summary is on the first page even on a busy merge request.
        let page = try await notes.list(
            mergeRequestIID: number,
            queryParameters: QueryParametersNotesMergeRequest(orderBy: "created_at", sort: "desc")
        )
        for note in page.data where note.body.hasPrefix(marker) {
            try await notes.delete(mergeRequestIID: number, objectID: note.id)
        }

        let body = marker + "\n" + renderer.render(report.blocks)
        _ = try await notes.create(mergeRequestIID: number, requestBody: .create(body: body))
    }
}
