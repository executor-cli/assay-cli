# Format

Format Swift files and folders with a fixed SwiftFormat rule set.

## Usage

```bash
assay format <paths> [--exclude <name-or-path> ...]
```

`<paths>` are files or folders. Relative paths such as `.` are resolved against the current directory.

```bash
assay format .
assay format Sources Tests --exclude Generated
```

## Excludes

The folders skipped are the union of the `format.defaultExcludes` setting (`.build` and `DerivedData` by default) and every `--exclude` flag. An entry is a folder name or a path. Repeat the flag to exclude several entries.

The Swift version SwiftFormat targets comes from the `format.swiftVersion` setting. See <doc:Configuration>.

## Continuous integration

`format` rewrites files in place and has no report or check mode. In CI, format and then fail when the working tree changed. See <doc:ContinuousIntegration>.

GitLab CI:

```yaml
format:
  image: ghcr.io/executor-cli/assay-cli:latest
  script:
    - assay format .
    - git diff --exit-code
```

GitHub Actions, listing the files to reformat in the job summary:

```yaml
format:
  runs-on: ubuntu-latest
  container: ghcr.io/executor-cli/assay-cli:latest
  steps:
    - uses: actions/checkout@v4
    - shell: bash
      run: |
        assay format .
        if ! git diff --quiet; then
          { echo '### Files to format'; echo '~~~text'; git diff --stat; echo '~~~'; } >> "$GITHUB_STEP_SUMMARY"
          exit 1
        fi
```
