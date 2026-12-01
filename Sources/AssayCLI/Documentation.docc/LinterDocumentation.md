# Lint documentation

Find declarations that are missing documentation comments, using SwiftLint's `missing_docs` rule.

## Usage

```bash
assay linter documentation <paths> [options]
```

```bash
assay linter documentation Sources --reporter console
```

## Options

It accepts the same options as <doc:LinterCode>, except `--config-file`: `--reporter`, `--filename`, `--report-path`, `--runner-name`, `--exclude`, `--throw-error` and `--verbose`.

Only the `missing_docs` rule runs, with its own bundled configuration.

## Continuous integration

Use a distinct `--filename` when the same pipeline also runs <doc:LinterCode>, so the two reports don't overwrite each other. See <doc:ContinuousIntegration>.

GitLab CI:

```yaml
lint:documentation:
  image: ghcr.io/executor-cli/assay-cli:latest
  script:
    - assay linter documentation Sources --filename swiftlint-docs.json --throw-error
  artifacts:
    when: always
    reports:
      codequality: swiftlint-docs.json
```

GitHub Actions:

```yaml
lint-documentation:
  runs-on: ubuntu-latest
  container: ghcr.io/executor-cli/assay-cli:latest
  steps:
    - uses: actions/checkout@v4
    - shell: bash
      run: |
        status=0
        { echo '### Missing documentation'; echo '~~~text'
           assay linter documentation Sources --reporter console --throw-error || status=$?
           echo '~~~'; } >> "$GITHUB_STEP_SUMMARY"
        exit "$status"
```
