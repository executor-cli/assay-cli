import CNIOBoringSSL
import Foundation
import NIOSSL
import Path
import SwiftLintFramework

/// SwiftLint traps if rules are registered after the rule list was first read, so a second lint in the same
/// process (tests, long-running hosts) must not register again. Global lets are initialized once,
/// thread-safely.
private let registerSwiftLintRulesOnce: Void = RuleRegistry.shared.register(rules: builtInRules + coreRules)

struct LinterServiceSwiftLint: LinterService {
    private let jsonEncoder: JSONEncoder
    private let fileResourceName: String
    // Immutable after init and only read by SwiftLint's configuration parser.
    private nonisolated(unsafe) let additionalConfiguration: [String: Any]
    private let onlyRule: [String]
    private let configFilePath: String?

    private let exclude: [String]

    init(
        fileResourceName: String,
        additionalConfiguration: [String: Any],
        onlyRule: [String],
        jsonEncoder: JSONEncoder,
        configFilePath: String? = nil,
        exclude: [String] = []
    ) {
        self.jsonEncoder = jsonEncoder
        self.fileResourceName = fileResourceName
        self.additionalConfiguration = additionalConfiguration
        self.onlyRule = onlyRule
        self.configFilePath = configFilePath
        self.exclude = exclude
    }

    func execute(
        forPaths paths: [Path.AbsolutePath],
        reporter: LinterType,
        verbose: Bool
    ) throws -> Data {
        let resolvedConfigURL = try resolveConfigURL()
        defer {
            if configFilePath == nil {
                try? FileManager.default.removeItem(at: resolvedConfigURL)
            }
        }

        _ = registerSwiftLintRulesOnce
        let ruleRegistry = RuleRegistry.shared

        let configuration: Configuration
        // `Configuration(parentConfiguration:dict:)` builds its rules from `dict` alone (the parent only
        // drives validation), so without overrides it would drop the file's rules.
        if configFilePath != nil || (additionalConfiguration.isEmpty && onlyRule.isEmpty) {
            configuration = Configuration(configurationFiles: [resolvedConfigURL])
        } else {
            let parentConfiguration = Configuration(
                configurationFiles: [resolvedConfigURL]
            )
            configuration = try Configuration(
                parentConfiguration: parentConfiguration,
                dict: additionalConfiguration,
                ruleList: ruleRegistry.list,
                onlyRule: onlyRule
            )
        }

        let lintableFiles = paths.flatMap {
            configuration.lintableFiles(
                inPath: URL(fileURLWithPath: $0.pathString),
                forceExclude: false,
                excludeByPrefix: false
            )
        }
        let swiftFiles = lintableFiles.filter { file in
            !Self.isExcluded(file.path?.path ?? "", matching: exclude)
        }

        // SwiftLint predates strict concurrency, so neither type is marked Sendable. Sharing them across
        // `parallelFlatMap` is safe: the configuration is never mutated while linting, and RuleStorage
        // serializes its writes on a barrier queue. SwiftLint shares both the same way in its own lint
        // command.
        nonisolated(unsafe) let sharedConfiguration = configuration
        nonisolated(unsafe) let storage = RuleStorage()

        let violations = swiftFiles.parallelFlatMap {
            Linter(file: $0, configuration: sharedConfiguration)
                .collect(into: storage)
                .styleViolations(using: storage)
        }

        return try generateData(violations: violations, type: reporter)
    }

    /// An entry without `/` matches any path component; an entry with `/` matches as a path fragment.
    static func isExcluded(_ path: String, matching excludes: [String]) -> Bool {
        let components = Set(path.split(separator: "/").map(String.init))
        return excludes.contains { entry in
            let normalized = entry.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            guard entry.contains("/") else { return components.contains(entry) }

            return path.contains("/" + normalized + "/") || path.hasSuffix("/" + normalized)
        }
    }

    private func resolveConfigURL() throws -> URL {
        if let configFilePath {
            guard FileManager.default.fileExists(atPath: configFilePath) else {
                throw LinterError.customConfigFileNotFound(path: configFilePath)
            }

            return URL(fileURLWithPath: configFilePath)
        }

        return try EmbeddedConfiguration.writeTemporaryFile(named: fileResourceName)
    }

    private static func generateFingerprint(_ violation: StyleViolation) -> String {
        let relativeFile = violation.location.file.map { URL(fileURLWithPath: $0.relativeDisplayPath) }
        let fingerprintLocation = Location(
            file: relativeFile,
            line: violation.location.line,
            character: violation.location.character
        )

        return [
            "\(fingerprintLocation)",
            "\(violation.ruleIdentifier)"
        ].joined().sha256()
    }

    private func generateData(violations: [StyleViolation], type: LinterType) throws -> Data {
        if type == .codeQuality {
            let elements = generateCodeQualityReport(violations: violations)
            return try jsonEncoder.encode(elements)
        } else {
            let elements = generateSwiftLintReport(violations: violations)
            return try jsonEncoder.encode(elements)
        }
    }

    private func generateCodeQualityReport(violations: [StyleViolation]) -> [Codeclimate] {
        violations.map { violation in
            Codeclimate(
                check_name: violation.ruleName,
                description: violation.reason,
                engine_name: "SwiftLint",
                fingerprint: LinterServiceSwiftLint.generateFingerprint(violation),
                severity: violation.severity == .error ? "major" : "minor",
                type: "issue",
                location: Codeclimate.Location(
                    lines: Codeclimate.Location.Line(
                        begin: violation.location.line,
                        end: violation.location.line
                    ),
                    path: violation.location.file?.relativeDisplayPath
                )
            )
        }
    }

    private func generateSwiftLintReport(violations: [StyleViolation]) -> [SwiftLintFile] {
        violations.map { violation in
            SwiftLintFile(
                character: violation.location.character,
                file: violation.location.file?.path,
                line: violation.location.line,
                reason: violation.reason,
                rule_id: violation.ruleIdentifier,
                severity: violation.severity == .error ? "major" : "minor",
                type: violation.severity.rawValue
            )
        }
    }
}

extension String {
    fileprivate func sha256() -> String {
        let data = Array(utf8)
        var hash = [UInt8](repeating: 0, count: Int(SHA256_DIGEST_LENGTH))

        data.withUnsafeBufferPointer { buffer in
            _ = CNIOBoringSSL_SHA256(buffer.baseAddress, buffer.count, &hash)
        }

        return hash.map { String(format: "%02x", $0) }.joined()
    }
}
