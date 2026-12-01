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
| Pull or merge request | One summary comment and one comment per issue on its line, when `REPORT_TOKEN` is set. | The same. |

The GitHub summary needs no setup: it is written whenever `GITHUB_STEP_SUMMARY` is set, and links are
built from `GITHUB_SERVER_URL`, `GITHUB_REPOSITORY` and `GITHUB_SHA`.

## Pull and merge request comments

Comments are posted automatically when the job runs for a pull or merge request and the `REPORT_TOKEN`
variable holds a token that may comment. Without the token, nothing is posted and the rest of the report
is unchanged.

- The summary comment starts with `<!-- executor-report -->`. Every run deletes the summaries of earlier
  runs and posts a new one, so the latest report is always the last comment.
- Each error and warning gets a comment on its line of the diff, up to 50 per run. A run keeps the
  comments of issues still there and deletes those of fixed issues. An issue on a line outside the diff
  gets no line comment but stays in the summary table.
- Every `assay` command of a job adds its section to the same report, kept in a file named after the job
  in the temporary folder. Run `linter code`, `linter documentation` and `deadcode` in one job: a command
  in another job replaces the summary comment and the line comments of the first one.
- A failure to post (missing permission, network) is printed as a warning and never fails the command.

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

      - run: assay linter code Sources --reporter console
        env:
          REPORT_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      - run: assay linter documentation Sources --reporter console
        env:
          REPORT_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      - run: assay deadcode . --reporter console
        env:
          REPORT_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

Grant the job `pull-requests: write` so `GITHUB_TOKEN` may comment:

```yaml
jobs:
  lint:
    permissions:
      contents: read
      pull-requests: write
```

The pull request number is read from the event payload (`GITHUB_EVENT_PATH`), so comments are only
posted for `pull_request` events. Pull requests from forks get a read-only `GITHUB_TOKEN`: their reports
stay in the log and the summary.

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

To get the merge request comments:

1. Create a project access token with the `api` scope (**Settings > Access tokens**). The job token
   (`CI_JOB_TOKEN`) cannot comment.
2. Store it as a masked CI/CD variable named `REPORT_TOKEN` (**Settings > CI/CD > Variables**).
3. Run the job in merge request pipelines, which set `CI_MERGE_REQUEST_IID`:

```yaml
lint:
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
```

`assay` reads the API address and the project from `CI_API_V4_URL` and `CI_PROJECT_ID`.

`deadcode` needs a macOS runner; on one, run
`assay deadcode . --filename gl-code-quality-deadcode.json` and declare that file the same way.
