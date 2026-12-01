import AppCore
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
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

    private struct Target {
        let notes: any NotesMergeRequestRepository
        let comments: any DiffCommentsRepository
        let linker: any SourceLinker
        let number: Int
    }

    static func make(for provider: CIProvider, environment: [String: String]) -> [any ReportDestination] {
        guard let token = environment[tokenKey], !token.isEmpty else { return [] }

        // GitHub caches comment lists for 60 s: a cached list would make the next command post duplicates.
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        let network = NetworkProviderFactory.create(
            networkService: URLSession(configuration: configuration),
            modifiers: [RequestModifierFactory.bearerToken(token: token)]
        )
        let target = switch provider {
        case .github: github(environment: environment, network: network)
        case .gitlab: gitlab(environment: environment, network: network)
        }
        guard let target else { return [] }

        let markdown = ReportRendererFactory.make(
            .markdown,
            environment: environment,
            isTerminal: false,
            linker: target.linker
        )
        return [
            PullRequestCommentDestination(notes: target.notes, number: target.number, renderer: markdown),
            InlineDiagnosticsDestination(comments: target.comments, number: target.number) { message in
                FileHandle.standardError.write(Data((message + "\n").utf8))
            }
        ]
    }

    /// The `pull_request.number` of the event payload; `nil` for events that are not about a pull request.
    static func pullRequestNumber(eventPath: String?) -> Int? {
        guard let eventPath, let data = FileManager.default.contents(atPath: eventPath) else { return nil }

        return (try? JSONDecoder().decode(GitHubEvent.self, from: data))?.pullRequest?.number
    }

    private static func github(environment: [String: String], network: any NetworkProvider) -> Target? {
        let repository = environment["GITHUB_REPOSITORY"]?.split(separator: "/").map(String.init) ?? []
        guard repository.count == 2,
              let baseURL = environment["GITHUB_API_URL"],
              let number = pullRequestNumber(eventPath: environment["GITHUB_EVENT_PATH"])
        else { return nil }

        return Target(
            notes: NotesMergeRequestRepositoryFactory.makeGithub(
                baseURL: baseURL,
                owner: repository[0],
                repo: repository[1],
                networkProvider: network
            ),
            comments: DiffCommentsRepositoryFactory.makeGithub(
                baseURL: baseURL,
                owner: repository[0],
                repo: repository[1],
                networkProvider: network
            ),
            linker: GitHubReportFactory.sourceLinker(environment: environment),
            number: number
        )
    }

    private static func gitlab(environment: [String: String], network: any NetworkProvider) -> Target? {
        guard let baseURL = environment["CI_API_V4_URL"],
              let projectID = environment["CI_PROJECT_ID"].flatMap(Int.init),
              let number = environment["CI_MERGE_REQUEST_IID"].flatMap(Int.init)
        else { return nil }

        return Target(
            notes: NotesMergeRequestRepositoryFactory.make(
                baseURL: baseURL,
                projectID: projectID,
                networkProvider: network
            ),
            comments: DiffCommentsRepositoryFactory.make(
                baseURL: baseURL,
                projectID: projectID,
                networkProvider: network
            ),
            linker: GitLabReportFactory.sourceLinker(environment: environment),
            number: number
        )
    }
}

/// The part of a GitHub Actions event payload that names the pull request.
private struct GitHubEvent: Decodable {
    struct PullRequest: Decodable {
        let number: Int
    }

    enum CodingKeys: String, CodingKey {
        case pullRequest = "pull_request"
    }

    let pullRequest: PullRequest?
}
