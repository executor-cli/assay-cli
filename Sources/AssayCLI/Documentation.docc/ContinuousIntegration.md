# Continuous integration

Run the linters on GitHub Actions or GitLab CI and get their results where you review code.

## Overview

`assay` detects the CI it runs on from the variables the CI sets: `GITHUB_ACTIONS=true` on GitHub
Actions, `GITLAB_CI=true` on GitLab CI. What it adds for `linter code`, `linter documentation` and
`deadcode`:

| Where | GitHub Actions | GitLab CI |
| --- | --- | --- |
| Job log (`--reporter console`) | A status line and one table of every issue. | The same. |
| Job summary | A Markdown table, with links to the source lines. Added for every reporter. | None. |
| Code Quality widget | None. | The `code-quality` report (the default reporter), declared as an artifact. |

Nothing has to be configured: the GitHub summary is written whenever `GITHUB_STEP_SUMMARY` is set,
and links are built from `GITHUB_SERVER_URL`, `GITHUB_REPOSITORY` and `GITHUB_SHA`.

## GitHub Actions

`deadcode` needs macOS, so a macOS runner covers every command.

```yaml
name: Lint

on:
  pull_request:

jobs:
  lint:
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4

      - name: Install assay
        run: |
          mkdir -p "$HOME/.local/bin"
          curl -fsSL https://github.com/executor-cli/assay-cli/releases/latest/download/assay-darwin-arm64.tar.gz \
            | tar -xz -C "$HOME/.local/bin"
          echo "$HOME/.local/bin" >> "$GITHUB_PATH"

      - run: assay linter code Sources --reporter console --throw-error
      - run: assay linter documentation Sources --reporter console
      - run: assay deadcode . --reporter console
```

Each step adds its own section (`SwiftLint`, `Documentation`, `Dead code`) to the summary of the run.
Use `if: always()` on the later steps to keep running them after a step fails.

## GitLab CI

The container image includes what SwiftLint needs at run time. Give each job its own report file:
GitLab merges every `codequality` report of the pipeline into the merge request widget.

```yaml
lint:
  stage: test
  image: ghcr.io/executor-cli/assay-cli:1
  script:
    - assay linter code Sources --filename gl-code-quality-swiftlint.json
    - assay linter documentation Sources --filename gl-code-quality-documentation.json
  artifacts:
    when: always
    reports:
      codequality:
        - gl-code-quality-swiftlint.json
        - gl-code-quality-documentation.json
```

Add a job with `--reporter console` to also see the table in the job log.

`deadcode` needs a macOS runner; on one, run
`assay deadcode . --filename gl-code-quality-deadcode.json` and declare that file the same way.
