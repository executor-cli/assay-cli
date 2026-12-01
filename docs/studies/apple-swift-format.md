# Study: Apple swift-format as a second formatter

> Design study for contributors (issue #18). Today `assay format` uses only
> [nicklockwood/SwiftFormat](https://github.com/nicklockwood/SwiftFormat). **Nothing described here is
> implemented yet**: the setting, types and services below are proposals, not existing features, and the
> user documentation (`Sources/AssayCLI/Documentation.docc/Format.md`, `Configuration.md`) stays as it is.

The study asks whether [Apple swift-format](https://github.com/swiftlang/swift-format) can be added as a
second formatter the user picks, with nicklockwood/SwiftFormat staying the default.

Every factual claim is labelled **Verified** (with how) or **Assumed** (still needs a trial build or an
upstream check). Trial builds were run in throwaway packages in a scratch directory, never on this
branch. Tool versions used: Xcode's `/usr/bin/swift` (Apple Swift 6.4.2, `swift format --version` printed
`6.4.4`) and the mise toolchain `swift` 6.4.2 (`mise.toml` line 11).

## Current state

- **Entry point.** `Formatter.Factory.default` returns
  `FormatterServiceSwiftFormat(formatterProvider: FormatterProviderSwiftFormat())`.
  **Verified**: `Sources/FormatKit/Format.swift` lines 7-13.
- **`FormatterService`** is the public protocol, `format(_ paths: [AbsolutePath], configuration:
  AppConfiguration, exclude: [String]) throws`, and is `Sendable`.
  **Verified**: `Sources/FormatKit/Format.swift` lines 15-21.
- **`FormatterProvider`** is internal, `format(_ paths: [AbsolutePath], args: String)`.
  `FormatterProviderSwiftFormat` routes `SwiftFormat.CLI.print` to stdout/stderr and calls
  `SwiftFormat.CLI.run(in:with:)` once per path. **Verified**: `Sources/FormatKit/Format.swift` lines 23-49.
  The library is imported as `@preconcurrency import SwiftFormat`. **Verified**: same file, line 4.
- **Fixed argument list.** `FormatterServiceSwiftFormat.format` merges `configuration.format.defaultExcludes`
  with the `--exclude` flags. `makeArguments(swiftVersion:exclude:)` de-duplicates them and returns one
  string: `.` followed by 27 options (from `--swiftversion` to `--doc-comments`) and a final `--exclude a,b`.
  **Verified**: `Sources/FormatKit/Format.swift` lines 58-111. All of these are listed under
  [Behaviour mapping](#behaviour-mapping).
- **Wiring.** `configure(_:)` resolves the configuration first, then registers `Formatter.Factory.default`
  under `FormatterServiceKey`. **Verified**: `Sources/App/App.swift` lines 11-18. `FormatterServiceKey.Value`
  is `FormatterService`. **Verified**: `Sources/App/ServiceKeys.swift` lines 11-13. `FormatCommand.run()`
  resolves `AppConfigurationKey` and `FormatterServiceKey` and calls `format(paths, configuration:, exclude:)`.
  **Verified**: `Sources/AssayCLI/Commands/FormatCommand.swift` lines 35-44.
- **Settings.** `AppCore.FormatConfiguration` has `swiftVersion` (default `"6.1"`) and `defaultExcludes`
  (default `[".build", "DerivedData"]`). **Verified**: `Sources/AppCore/FormatConfiguration.swift` lines 3-25.
  `AppConfiguration` reads them from the `ConfigKey`s `swiftVersion` and `defaultExcludes`, with the same
  defaults. **Verified**: `Sources/AppConfiguration/FormatConfiguration.swift` lines 5-23. The reader is
  scoped to `format`, so the keys are `format.swiftVersion` and `format.defaultExcludes`.
  **Verified**: `Sources/AppConfiguration/AppConfiguration.swift` line 7,
  `Sources/AssayCLI/Documentation.docc/Configuration.md` lines 27-28. The env var form is
  `FORMAT_SWIFT_VERSION`. **Verified**: `README.md` line 37, `Configuration.md` line 36.
- **Tests.** `Tests/FormatKitTests/FormatterServiceSwiftFormatTests.swift` tests the service through
  `Tests/FormatKitTests/mocks/FormatterProviderMock.swift`, which records the paths and the argument
  string. **Verified**: both files.

## Dependency feasibility

### The module clash

Both packages ship a library product **and** a target named `SwiftFormat`:

- nicklockwood/SwiftFormat 0.63.1: `.library(name: "SwiftFormat", targets: ["SwiftFormat"])`.
  **Verified**: `.build/checkouts/SwiftFormat/Package.swift` (tag `0.63.1`, matching `Package.resolved`).
- Apple swift-format 604.0.0: `.library(name: "SwiftFormat", targets: ["SwiftFormat"])` and
  `.target(name: "SwiftFormat", ...)`. **Verified**:
  <https://github.com/swiftlang/swift-format/blob/604.0.0/Package.swift> (lines 22-25, 42-50).

`FormatKit` depends on nicklockwood's product. **Verified**: `Package.swift` lines 112-120.

SwiftPM rejects the combination outright, even before compiling. **Verified** by a scratch package
depending on both products (`exact: "0.63.1"` and `exact: "604.0.0"`); `swift build` printed:

```
error: multiple packages ('swift-format', 'swiftformat') declare targets with a conflicting name:
'SwiftFormat'; target names need to be unique across the package graph
```

### Options

| Option | Pros | Cons |
|---|---|---|
| **A. SwiftPM `moduleAliases`** on one or both products (e.g. `moduleAliases: ["SwiftFormat": "AppleSwiftFormat"]`) | In-process, typed API (`SwiftFormatter`, `Configuration`); no runtime dependency on a toolchain | **Does not work today.** **Verified**: the same scratch package with `moduleAliases` on Apple's product, then on both products, failed with the same `conflicting name` error plus `warning: module alias for target 'SwiftFormat' ... does not match any recursive target dependency of product 'SwiftFormat'`, with both the default build system and `--build-system native`. Also blocked by the swift-syntax constraint below |
| **B. A separate target** (e.g. `AppleFormatKit`) that alone depends on Apple's product | Keeps the two libraries out of each other's imports; clean seam per formatter | **Does not solve the clash on its own**: target names must be unique across the whole package graph, not per target. **Verified**: a scratch package with `T` → nicklockwood and `AppleFormatKit` → Apple failed with the same error. Only useful combined with A, so it inherits A's failure and the swift-syntax constraint |
| **C. Run the toolchain's `swift format` binary** (`swift-format format --in-place --configuration <json> <files>`) as a subprocess | No new package dependency, no module clash, no swift-syntax conflict, no build-time or binary-size cost; the formatter version follows the user's toolchain | Needs `swift-format` on `PATH` at run time (see [Costs](#costs)); output depends on the installed toolchain version; spawning a process and parsing diagnostics instead of calling an API |

The binary exists in both local toolchains: `xcrun --find swift-format` printed the Xcode toolchain path and
`which swift-format` printed the mise 6.4.2 path. `swift format format --in-place --configuration
'{"version":1,"lineLength":110,"indentation":{"spaces":4},"rules":{"GroupNumericLiterals":true}}' A.swift`
exited 0 and rewrote `a+b` to `a + b` and `1000000` to `1_000_000`. **Verified** by running it on a scratch
file. The repo has no subprocess code today (`rg 'Process\(\)|executableURL' Sources` finds nothing), so
option C introduces the first one. **Verified** by that command.

### The swift-syntax constraint

- `Package.resolved` pins `swift-syntax` at `605.0.0-prerelease-2026-06-26` (revision `a8b1c535…`).
  **Verified**: `Package.resolved`, `swift-syntax` entry.
- SwiftLint 0.65.1 (the resolved version) requires it **exactly**:
  `.package(url: ".../swift-syntax.git", exact: "605.0.0-prerelease-2026-06-26")`. **Verified**:
  `.build/checkouts/SwiftLint/Package.swift` line 39 at tag `0.65.1`
  (<https://github.com/realm/SwiftLint/blob/0.65.1/Package.swift>).
- The Periphery fork (revision `35987082…`) requires `"605.0.0-prerelease-2026-06-26" ..< "606.0.0"`.
  **Verified**: `.build/checkouts/periphery/Package.swift` line 12 at that revision.
- nicklockwood/SwiftFormat has no swift-syntax dependency (its manifest declares no dependencies).
  **Verified**: `.build/checkouts/SwiftFormat/Package.swift`.
- The newest Apple swift-format release is **604.0.0** (2026-09-16); it requires `swift-syntax` `from:
  "604.0.0"`, i.e. `604.0.0 ..< 605.0.0`. **Verified**: `gh api repos/swiftlang/swift-format/releases`
  and <https://github.com/swiftlang/swift-format/blob/604.0.0/Package.swift> line 207. 603.0.0 requires
  `from: "603.0.0"`. **Verified**: same file at tag `603.0.0`. There is no `605.*` tag yet. **Verified**:
  `git ls-remote --tags https://github.com/swiftlang/swift-format.git` lists no `605` release tag.
- So no released Apple swift-format can share a graph with SwiftLint 0.65.1. **Verified**: a scratch package
  with SwiftLint `exact: "0.65.1"` and swift-format `from: "604.0.0"` failed `swift package resolve` with
  `'swift-format' is incompatible with 'swiftlint' because 'swiftlint' 0.65.1 depends on 'swift-syntax'
  605.0.0-prerelease-2026-06-26`.
- `main` and `release/6.5.x` of swift-format depend on swift-syntax **by branch** (`branch: "main"` /
  `branch: "release/6.5.x"`). **Verified**: `Package.swift` on those branches via `gh api`. Pinning
  swift-format to `release/6.5.x` *does* resolve, but SwiftPM then moves swift-syntax to the branch
  `release/6.5.x` (revision `60f0e15f…`), silently overriding SwiftLint's exact pin. **Verified**: the
  scratch `Package.resolved` after `swift package resolve`. Whether SwiftLint and Periphery still compile
  against that branch is **Assumed** unknown (no full build was run), and a branch dependency would make
  release builds non-reproducible.

Conclusion: linking the library (A or A+B) is blocked twice today, by the module clash and by swift-syntax.
It becomes worth a retry only when a swift-format `605.x` release exists and SwiftPM's module aliasing
accepts this graph. Option C has neither problem.

## Selection

Proposal (not implemented):

- **Setting**: `format.formatter`, values `swiftformat` (**default**, today's behaviour) and `swift-format`.
- **Env var**: `FORMAT_FORMATTER`, following the existing `FORMAT_SWIFT_VERSION` pattern (`format` scope +
  key). **Verified** pattern: `README.md` line 37. That `FORMAT_FORMATTER` maps to `format.formatter` the
  same way is **Assumed** (it follows from the swift-configuration env provider's key mapping, not tested).
- **`AppCore`**: a `String`-backed enum next to `FormatConfiguration`, e.g.
  `public enum FormatterKind: String, Sendable { case swiftformat; case swiftFormat = "swift-format" }`,
  and a new `public var formatter: FormatterKind` field on `FormatConfiguration`, defaulting to
  `.swiftformat` in `FormatConfiguration.default` (`Sources/AppCore/FormatConfiguration.swift`).
- **`AppConfiguration`**: a `fileprivate static let formatter = ConfigKey(["formatter"])` beside
  `swiftVersion` / `defaultExcludes` in `Sources/AppConfiguration/FormatConfiguration.swift`, read with a
  default of `swiftformat`. swift-configuration can read a `RawRepresentable` string directly
  (`config.string(forKey:as:default:)`): **Assumed**, to be checked against the resolved swift-configuration
  version. An unknown value should fail with a clear error rather than fall back silently (open question
  below).
- **Picking the service**: replace the parameterless `Formatter.Factory.default` with
  `Formatter.Factory.make(_ kind: FormatterKind) -> any FormatterService` (keeping `default` as
  `make(.swiftformat)` if anything else uses it), and in `Sources/App/App.swift` register
  `Formatter.Factory.make(configuration.format.formatter)`. This works because `configure(_:)` already has
  the resolved `configuration` before the registration. **Verified**: `Sources/App/App.swift` lines 12-18.
  `FormatCommand` needs no change, since it only sees `FormatterService`. **Verified**:
  `Sources/AssayCLI/Commands/FormatCommand.swift` lines 35-44.

## Behaviour mapping

How each option in `makeArguments` (`Sources/FormatKit/Format.swift` lines 81-109) would map onto Apple
swift-format's configuration. The leading `.` is the path argument, not an option: SwiftFormat runs in each
given path, and swift-format would receive the file list instead.

Sources: swift-format keys from
[Configuration.md](https://github.com/swiftlang/swift-format/blob/604.0.0/Documentation/Configuration.md),
rules from
[RuleDocumentation.md](https://github.com/swiftlang/swift-format/blob/604.0.0/Documentation/RuleDocumentation.md),
defaults from `swift-format dump-configuration` (6.4.2). A row is **Verified** when the key or rule (or its
absence) was checked in those documents; the behavioural comparison in the notes is **Assumed** unless
stated, because no side-by-side formatting run was done.

| SwiftFormat option | Apple swift-format equivalent | Status | Notes |
|---|---|---|---|
| `--swiftversion <format.swiftVersion>` | none | none | swift-format parses with its bundled swift-syntax; its CLI has no language-version option, only `--enable-experimental-feature`. **Verified**: `swift-format format --help` |
| `--ifdef outdent` | `indentConditionalCompilationBlocks: false` | approximate | swift-format only has "indent body" vs "don't indent body"; SwiftFormat's `outdent` also moves the directives themselves. **Verified** key (Configuration.md); behaviour **Assumed** |
| `--wraparguments before-first` | `lineBreakBeforeEachArgument: true` | approximate | Puts every argument on its own line once a list wraps; not identical placement of the first argument and closing paren. **Verified** key; behaviour **Assumed** |
| `--wrapparameters before-first` | `lineBreakBeforeEachArgument: true` (same key) | approximate | The key's description covers "function arguments when a declaration is wrapped", so it also drives parameters; arguments and parameters cannot be set separately. **Verified** key text; behaviour **Assumed** |
| `--wrapcollections before-first` | no key; pretty printer default | approximate | swift-format has no collection-wrapping key; its pretty printer breaks collection elements when they exceed `lineLength`. **Verified** absence of key; behaviour **Assumed** |
| `--funcattributes prev-line` | none | none | `lineBreakBetweenDeclarationAttributes` only breaks *between* attributes, not between attributes and the declaration. **Verified** (Configuration.md) |
| `--typeattributes prev-line` | none | none | Same as `--funcattributes`. **Verified** (Configuration.md) |
| `--trailingCommas never` | `multilineTrailingCommaBehavior: "neverUsed"` | equivalent | "trailing commas are removed even in multi-line lists". **Verified** (Configuration.md) |
| `--enable isEmpty` | none | none | No rule rewrites `count == 0` to `isEmpty`. **Verified** (rule list) |
| `--enable blockComments` | `NoBlockComments` | none | `NoBlockComments` is a linter-only rule, so `format` does not convert block comments. **Verified** (RuleDocumentation.md) |
| `--enable wrapEnumCases` | `OneCasePerLine` | approximate | Only splits cases that have associated or raw values. **Verified** (RuleDocumentation.md) |
| `--disable wrapMultilineStatementBraces` | nothing to disable | equivalent | No swift-format rule moves `{` onto its own line. **Verified** (rule list); that the pretty printer keeps `{` at line end is **Assumed** |
| `--disable preferKeyPath` | nothing to disable | equivalent | No rule turns closures into key paths. **Verified** (rule list) |
| `--disable opaqueGenericParameters` | nothing to disable | equivalent | No rule rewrites generics to `some`. **Verified** (rule list) |
| `--disable preferForLoop` | `rules.ReplaceForEachWithForLoop: false` | equivalent | The rule is on by default, so it must be turned off explicitly. **Verified**: `dump-configuration` shows `"ReplaceForEachWithForLoop" : true` |
| `--header strip` | none | none | No file-header key or rule. **Verified** (Configuration.md, rule list) |
| `--self init-only` | none | none | No explicit-`self` rule. **Verified** (rule list) |
| `--decimalgrouping 3` | `rules.GroupNumericLiterals: true` | approximate | Groups decimals every 3 digits (hex 4, binary 8); SwiftFormat's threshold may differ. **Verified** rule text and scratch run (`1000000` → `1_000_000`); threshold **Assumed** |
| `--stripunusedargs closure-only` | none | none | No unused-argument rule. **Verified** (rule list) |
| `--extensionacl on-declarations` | `rules.NoAccessLevelOnExtensionDeclaration: true` | equivalent | Moves the access level from the extension to each member. **Verified** (RuleDocumentation.md; on by default per `dump-configuration`) |
| `--importgrouping testable-last` | `rules.OrderedImports: true`, `orderedImports.shouldGroupImports: true` | approximate | Groups regular, declaration, `@_implementationOnly`, then `@testable` imports with blank lines between groups, so `@testable` comes last but extra grouping applies. **Verified** (Configuration.md) |
| `--maxwidth 110` | `lineLength: 110` | equivalent | Default is 100, so it must be set. **Verified** (Configuration.md, `dump-configuration`); line-breaking algorithms differ (**Assumed**) |
| `--enable preferCountWhere` | none | none | **Verified** (rule list) |
| `--enable blankLinesAfterGuardStatements` | none | none | **Verified** (rule list) |
| `--enable emptyExtensions` | none | none | **Verified** (rule list) |
| `--enable privateStateVariables` | none | none | **Verified** (rule list) |
| `--doc-comments before-declarations` | none | none | `UseTripleSlashForDocumentationComments` only rewrites `/** */` to `///`; nothing decides comment kind by position. **Verified** (RuleDocumentation.md) |
| `--exclude <merged excludes>` | no CLI flag | approximate | See below. **Verified**: `swift-format format --help` has no exclude option |

Outside `makeArguments`, the defaults also differ: swift-format indents with **2 spaces** by default
(**Verified**: `dump-configuration` shows `"indentation" : { "spaces" : 2 }`), while SwiftFormat defaults to
4 (**Assumed**, its documented default). The generated swift-format configuration should therefore also set
`indentation.spaces: 4`.

**Excludes.** swift-format has no exclude option; its only skip mechanisms are the
`// swift-format-ignore-file` comment and per-node `// swift-format-ignore`. **Verified**:
[IgnoringSource.md](https://github.com/swiftlang/swift-format/blob/604.0.0/Documentation/IgnoringSource.md)
and `--help`. So the new service would walk each given path itself, skip directories whose name is in the
merged `defaultExcludes` + `--exclude` list (same merge and de-duplication as today), and pass the remaining
`.swift` files to `swift-format format --in-place`. That is approximate: SwiftFormat's `--exclude` also accepts
glob patterns (**Assumed**), which a name match would not cover.

**Swift version.** `format.swiftVersion` cannot carry over: swift-format has no language-version setting
(row 1). With `format.formatter: swift-format` the value would be ignored, and the docs would say so.

Net result: of 28 rows, 7 are equivalent, 8 approximate and 13 have no equivalent. Apple swift-format
reproduces the general shape of the current style but not the house style; choosing it means choosing a
different style, which suits a user-selected, non-default formatter.

## Costs

| | Option C (binary) | Options A/B (library) |
|---|---|---|
| Build time | No new package, so no change beyond a few hundred lines of Swift. **Assumed** (no new dependency is the verified part) | Adds swift-format's `SwiftFormat` module (Swift 5 language mode, **Verified**: its `Package.swift` `swiftLanguageModes: [.v5]`), `swift-markdown` and its C dependency; swift-syntax is already built for SwiftLint. Likely a moderate increase. **Assumed**, not measured because the graph does not resolve |
| Binary size | Negligible. **Assumed** | Several MB more: the standalone `swift-format` binary is 41 MB (**Verified**: `ls -la` of the mise 6.4.2 `usr/bin/swift-format`), but most of that is swift-syntax, which `assay` (65 MB release build today, **Verified**: `ls -la .build/release/assay` in the main checkout) already links. **Assumed** |
| macOS | Works with Xcode or a swift.org toolchain on `PATH`. **Verified** locally for both | Would work (swift-format supports macOS 13+, **Verified**: its `Package.swift` platforms) once resolvable |
| Linux tarballs (static, `--static-swift-stdlib`) | Build unaffected. At run time the user needs `swift-format` on `PATH`; swift.org Linux toolchains ship it since Swift 6.0. **Assumed** (not checked on Linux). `release-binaries.yml` builds `linux-x86_64` and `linux-arm64` on `ubuntu-24.04` runners. **Verified**: `.github/workflows/release-binaries.yml` lines 34-39 | Would link statically like SwiftLint does. **Assumed** |
| Docker image | The runtime image is plain `ubuntu:24.04` without a toolchain, so `swift-format` would have to be copied from the `swift:6.4.2-noble` builder stage, or the setting would fail inside the image. **Verified**: `Dockerfile` lines 5-7; presence of `/usr/bin/swift-format` in the builder image **Assumed** | No change |

## Recommendation

**Go**, with **option C: run the toolchain's `swift-format` binary as a subprocess.** It is the only option
that works today: linking the library is blocked by the `SwiftFormat` target-name clash, which
`moduleAliases` did not fix in a trial, and by swift-syntax, since no swift-format release accepts the
`605.0.0-prerelease-2026-06-26` pin that SwiftLint requires exactly. Option C also costs nothing in build
time or binary size and leaves `Package.swift` and `Package.resolved` untouched. Revisit A+B when swift-format
ships a `605.x` release and SwiftPM accepts the aliased graph.

**First slice (one pull request)**

- `Sources/AppCore/FormatConfiguration.swift`: add `FormatterKind` and the `formatter` field (default
  `.swiftformat`).
- `Sources/AppConfiguration/FormatConfiguration.swift`: read `ConfigKey(["formatter"])`, default
  `swiftformat`, error on unknown values.
- `Sources/FormatKit/Format.swift` (or a new `Sources/FormatKit/AppleSwiftFormat.swift`):
  `Formatter.Factory.make(_:)`; `FormatterServiceAppleSwiftFormat`, which merges excludes, collects `.swift`
  files outside excluded folders and builds a fixed JSON configuration from the `equivalent` and
  `approximate` rows (plus `indentation.spaces: 4`); and `FormatterProviderAppleSwiftFormat`, which runs
  `swift-format format --in-place --configuration <json> <files>` through `Foundation.Process`, forwards its
  stdout/stderr, and throws when the binary is missing or exits non-zero.
- `Sources/App/App.swift`: register `Formatter.Factory.make(configuration.format.formatter)`.
- `Sources/AssayCLI/Documentation.docc/Format.md` and `Configuration.md`, `README.md`: document the setting,
  `FORMAT_FORMATTER`, the toolchain requirement and that `format.swiftVersion` is ignored by `swift-format`.
- Tests (Swift Testing, like the existing ones):
  - `Tests/FormatKitTests/FormatterServiceAppleSwiftFormatTests.swift` with a provider mock in
    `Tests/FormatKitTests/mocks/`: forwards the collected files, skips merged default and CLI excludes, and
    the JSON configuration contains `lineLength` 110, `multilineTrailingCommaBehavior` `neverUsed`,
    `ReplaceForEachWithForLoop` `false` and `indentation.spaces` 4.
  - A factory test: `make(.swiftformat)` and `make(.swiftFormat)` return the matching service types.
  - `Tests/AppConfigurationTests`: `format.formatter` defaults to `swiftformat`, reads `swift-format`, and
    rejects an unknown value.

**Open questions**

1. Setting name: `format.formatter` with `swiftformat` / `swift-format` reads well but the two values differ
   only by a hyphen. Would `nicklockwood` / `apple` be clearer?
2. Unknown value: fail at start-up (proposed) or fall back to `swiftformat`?
3. Should `swift-format` mode honour a project's own `.swift-format` file instead of (or merged with) the
   fixed configuration?
4. Which `swift-format` binary: `PATH` lookup only, `xcrun --find swift-format` on macOS, or a
   `format.swiftFormatPath` override?
5. Should the Docker image ship `swift-format` (copied from the builder stage), or document that the setting
   is unsupported there?
6. Should `format.swiftVersion` warn when set together with `swift-format`, since it is ignored?
7. Is a minimum `swift-format` version needed (for example for `multilineTrailingCommaBehavior`), and should
   assay check `swift-format --version`?
