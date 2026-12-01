import AppCore
import Testing

struct CIProviderTests {
    @Test("detects GitHub Actions, GitLab CI, or no CI")
    func detects() {
        #expect(CIProvider.detect(in: ["GITHUB_ACTIONS": "true"]) == .github)
        #expect(CIProvider.detect(in: ["GITLAB_CI": "true"]) == .gitlab)
        #expect(CIProvider.detect(in: [:]) == nil)
    }
}
