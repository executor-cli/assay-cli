import Foundation

/// SwiftLint configurations compiled into the binary, so `assay` needs no resource bundle on disk.
enum EmbeddedConfiguration {
    static func contents(named name: String) -> [UInt8]? {
        switch name {
        case "com.raywenderlich.swiftlint":
            PackageResources.com_raywenderlich_swiftlint_yml
        case "swiftlint-missingdoc":
            PackageResources.swiftlint_missingdoc_yml
        default:
            nil
        }
    }

    /// SwiftLint only loads configurations from files, so the embedded bytes are materialized in a temporary
    /// file.
    static func writeTemporaryFile(named name: String) throws -> URL {
        guard let contents = contents(named: name) else { throw LinterError.missingSwiftLintYamlFile }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("assay-\(name)-\(UUID().uuidString).yml", isDirectory: false)
        try Data(contents).write(to: url, options: .atomic)
        return url
    }
}
