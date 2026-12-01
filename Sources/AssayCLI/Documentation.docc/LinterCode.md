# Lint code

Check Swift code quality and style with SwiftLint.

## Usage

```bash
assay linter code <paths> [options]
```

```bash
assay linter code . --reporter console
assay linter code Sources --reporter code-quality --report-path reports --throw-error
```

## Options

| Option | Description |
| --- | --- |
| `--reporter` | `code-quality` (default), `console` or `json`. |
| `--filename` | Name of the generated report. Default `gl-code-quality-report.json`. |
| `--report-path` | Folder for the report. Default: the current directory. |
| `--runner-name` | Prefix for the report name, e.g. `--runner-name ios` writes `ios.gl-code-quality-report.json`. Default: none. |
| `--config-file` | A `.swiftlint.yml` that replaces the bundled configuration entirely. |
| `--exclude` | A folder name or path to skip. Repeatable. |
| `--throw-error` | Exit with an error when violations are found. |
| `--verbose` | Print detailed information. |

`code-quality` and `json` write a report file. `console` prints to the terminal.

## Excludes

The folders skipped are the union of the `linter.defaultExcludes` setting (`.build`, `DerivedData`, `Carthage` and `Pods` by default), every `--exclude` flag, and the `excluded` entries of the SwiftLint configuration in use. See <doc:Configuration>.

## Continuous integration

`--throw-error` makes the job fail when violations are found. The report is written first, so it is still published. See <doc:ContinuousIntegration>.

GitLab CI, with findings in the merge request's Code Quality widget:

```yaml
lint:code:
  image: ghcr.io/executor-cli/assay-cli:latest
  script:
    - assay linter code Sources --throw-error
  artifacts:
    when: always
    reports:
      codequality: gl-code-quality-report.json
```

GitHub Actions, with findings in the job summary:

```yaml
lint-code:
  runs-on: ubuntu-latest
  container: ghcr.io/executor-cli/assay-cli:latest
  steps:
    - uses: actions/checkout@v4
    - shell: bash
      run: |
        status=0
        { echo '### SwiftLint'; echo '~~~text'
           assay linter code Sources --reporter console --throw-error || status=$?
           echo '~~~'; } >> "$GITHUB_STEP_SUMMARY"
        exit "$status"
```
