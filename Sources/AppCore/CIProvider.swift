import Foundation

/// The CI service `assay` runs on, read from the variables each service sets.
public enum CIProvider: Sendable, Equatable {
    case github
    case gitlab

    /// `nil` outside GitHub Actions and GitLab CI.
    public static func detect(in environment: [String: String]) -> CIProvider? {
        if environment["GITHUB_ACTIONS"] == "true" { return .github }
        if environment["GITLAB_CI"] == "true" { return .gitlab }
        return nil
    }
}
