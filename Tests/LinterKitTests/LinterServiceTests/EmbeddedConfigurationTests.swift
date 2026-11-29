import Foundation
import Testing
@testable import LinterKit

struct EmbeddedConfigurationTests {
    @Test(arguments: ["com.raywenderlich.swiftlint", "swiftlint-missingdoc"])
    func embedsBundledConfiguration(named name: String) throws {
        let contents = try #require(EmbeddedConfiguration.contents(named: name))

        #expect(String(decoding: contents, as: UTF8.self).contains("excluded:"))
    }

    @Test
    func returnsNilForUnknownConfiguration() {
        #expect(EmbeddedConfiguration.contents(named: "definitely-not-embedded") == nil)
    }

    @Test
    func writesEmbeddedConfigurationToTemporaryFile() throws {
        let url = try EmbeddedConfiguration.writeTemporaryFile(named: "swiftlint-missingdoc")
        defer { try? FileManager.default.removeItem(at: url) }

        let written = try Data(contentsOf: url)
        #expect(Array(written) == EmbeddedConfiguration.contents(named: "swiftlint-missingdoc"))
    }

    @Test
    func throwsWhenWritingUnknownConfiguration() {
        #expect(throws: LinterError.missingSwiftLintYamlFile) {
            try EmbeddedConfiguration.writeTemporaryFile(named: "definitely-not-embedded")
        }
    }
}
