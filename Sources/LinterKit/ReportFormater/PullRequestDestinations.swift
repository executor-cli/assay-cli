import AppCore
import Foundation
import GitProviderNetwork
import GitProviderNetworkGithub
import GitProviderNetworkGitlab
import NetworkingMiddle
import ReportKit
import ReportKitCI
import ReportKitGitHub
import ReportKitGitLab
import ReportKitPullRequest

/// The summary comment and the line comments of the pull request (GitHub) or merge request (GitLab) the job
/// runs for. Posting is automatic when `REPORT_TOKEN` is set and the job runs for a pull or merge request.
enum PullRequestDestinations {
    static let tokenKey = "REPORT_TOKEN"

    static func make(for provider: CIProvider, environment: [String: String]) -> [any ReportDestination] {
        guard let token = environment[tokenKey], !token.isEmpty else { return [] }

        let network = NetworkProviderFactory.create(
            networkService: URLSession.shared,
            modifiers: [RequestModifierFactory.bearerToken(token: token)]
        )
        let notes: any NotesMergeRequestRepository
        let comments: any DiffCommentsRepository
        let linker: any SourceLinker
        let number: Int

        switch provider {
        case .github:
            let repository = environment["GITHUB_REPOSITORY"]?.split(separator: "/").map(String.init) ?? []
            guard repository.count == 2,
                  let baseURL = environment["GITHUB_API_URL"],
                  let pullRequest = pullRequestNumber(eventPath: environment["GITHUB_EVENT_PATH"])
            else { return [] }

            notes = NotesMergeRequestRepositoryFactory.makeGithub(
                baseURL: baseURL,
                owner: repository[0],
                repo: repository[1],
                networkProvider: network
            )
            comments = DiffCommentsRepositoryFactory.makeGithub(
                baseURL: baseURL,
                owner: repository[0],
                repo: repository[1],
                networkProvider: network
            )
            linker = GitHubReportFactory.sourceLinker(environment: environment)
            number = pullRequest
        case .gitlab:
            guard let baseURL = environment["CI_API_V4_URL"],
                  let projectID = environment["CI_PROJECT_ID"].flatMap(Int.init),
                  let mergeRequest = environment["CI_MERGE_REQUEST_IID"].flatMap(Int.init)
            else { return [] }

            notes = NotesMergeRequestRepositoryFactory.make(
                baseURL: baseURL,
                projectID: projectID,
                networkProvider: network
            )
            comments = DiffCommentsRepositoryFactory.make(
                baseURL: baseURL,
                projectID: projectID,
                networkProvider: network
            )
            linker = GitLabReportFactory.sourceLinker(environment: environment)
            number = mergeRequest
        }

        let markdown = ReportRendererFactory.make(
            .markdown,
            environment: environment,
            isTerminal: false,
            linker: linker
        )
        return [
            PullRequestCommentDestination(notes: notes, number: number, renderer: markdown),
            InlineDiagnosticsDestination(comments: comments, number: number) { message in
                FileHandle.standardError.write(Data((message + "\n").utf8))
            }
        ]
    }

    /// The `pull_request.number` of the event payload; `nil` for events that are not about a pull request.
    static func pullRequestNumber(eventPath: String?) -> Int? {
        struct Event: Decodable {
            struct PullRequest: Decodable {
                let number: Int
            }

            enum CodingKeys: String, CodingKey {
                case pullRequest = "pull_request"
            }

            let pullRequest: PullRequest?
        }

        guard let eventPath, let data = FileManager.default.contents(atPath: eventPath) else { return nil }

        return (try? JSONDecoder().decode(Event.self, from: data))?.pullRequest?.number
    }
}
