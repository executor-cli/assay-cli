# Continuous integration

Run `assay` in GitLab CI or GitHub Actions and surface its findings where reviewers look.

## Overview

The two platforms show results in different places:

| Platform | Where findings show | What `assay` writes |
| --- | --- | --- |
| GitLab CI | The merge request's Code Quality widget and the pipeline's Code Quality tab | `--reporter code-quality`: a GitLab Code Quality (CodeClimate) JSON file, declared as a `codequality` report artifact |
| GitHub Actions | The workflow run's job summary | `--reporter console`: plain text, appended to `$GITHUB_STEP_SUMMARY` |

The Code Quality report is GitLab's counterpart to the GitHub job summary. GitLab also compares it with the target branch, so the merge request lists only the findings the change introduced or fixed.

Every command ends the job with an error once its report is written, so the pipeline fails and the report is still published:

| Command | Fails the job when | Code Quality report |
| --- | --- | --- |
| <doc:LinterCode> | violations are found, with `--throw-error` | yes |
| <doc:LinterDocumentation> | undocumented declarations are found, with `--throw-error` | yes |
| <doc:DeadCode> | unused code is found (always) | yes |
| <doc:Format> | never on its own: check `git diff` afterwards | no |

## The Code Quality report

`--reporter code-quality` writes `gl-code-quality-report.json` to `--report-path` (the current directory by default). Each finding looks like this:

```json
[
  {
    "check_name": "Identifier Name",
    "description": "Variable name 'x' should be between 3 and 40 characters long",
    "engine_name": "SwiftLint",
    "fingerprint": "c4238117ed84f95c6822407273deeb0488e6c0c624006b7dccf8d9b25a2f6aa7",
    "severity": "MAJOR",
    "type": "issue",
    "location": { "path": "Sources/App/Feature.swift", "lines": { "begin": 12, "end": 12 } }
  }
]
```

The `fingerprint` is computed from the file path relative to the working directory, the line, the column and the rule. Run `assay` from the repository root so fingerprints stay stable between pipelines and GitLab can tell new findings from existing ones.

Give each job its own `--filename` when several jobs publish reports in one pipeline. GitLab merges every `codequality` artifact of the pipeline.

## GitLab CI

The container image contains `assay`, so a Linux job only needs `image:`. `artifacts:when: always` uploads the report even when `assay` fails the job.

```yaml
stages: [lint]

.assay:
  stage: lint
  image: ghcr.io/executor-cli/assay-cli:latest
  artifacts:
    when: always
    expire_in: 1 week

lint:code:
  extends: .assay
  script:
    - assay linter code Sources --filename swiftlint-code.json --throw-error
  artifacts:
    reports:
      codequality: swiftlint-code.json

lint:documentation:
  extends: .assay
  script:
    - assay linter documentation Sources --filename swiftlint-docs.json --throw-error
  artifacts:
    reports:
      codequality: swiftlint-docs.json

format:
  extends: .assay
  script:
    - assay format .
    - git diff --exit-code
```

<doc:DeadCode> needs a macOS runner. See its article for that job.

## GitHub Actions

Run the steps in the same container image, and wrap the console output in a code block in the job summary. Capture the exit code instead of stopping at the failure, so the summary is complete before the step fails.

```yaml
jobs:
  lint:
    runs-on: ubuntu-latest
    container: ghcr.io/executor-cli/assay-cli:latest
    steps:
      - uses: actions/checkout@v4

      - name: Lint code
        shell: bash
        run: |
          status=0
          {
            echo '### SwiftLint'
            echo '~~~text'
            assay linter code Sources --reporter console --throw-error || status=$?
            echo '~~~'
          } >> "$GITHUB_STEP_SUMMARY"
          exit "$status"
```

The output goes to the summary instead of the step log. Pipe it through `tee -a "$GITHUB_STEP_SUMMARY"` with `set -o pipefail` if you want it in both.

## Topics

### Commands

- <doc:LinterCode>
- <doc:LinterDocumentation>
- <doc:DeadCode>
- <doc:Format>
